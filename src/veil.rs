//! Keeps a new window unseen from before it is first shown. The shell can hide a window (see `cloak.rs`) only some ms after that, and
//! shows it once more when it takes note of it: a blink before the effect. A window is made a moment before it is shown, though, and
//! any program may make another's see-through. That waits until the window's program takes messages: where it shows the window first,
//! the cloak alone remains.
//!
//! As with the cloak, no window may stay unseen: each carries a mark for the next start.

use std::sync::Mutex;
use std::sync::atomic::{AtomicBool, Ordering::Relaxed};
use std::time::{Duration, Instant};
use windows::Win32::Foundation::{COLORREF, HANDLE, HWND, RECT};
use windows::Win32::Graphics::Gdi::{GetMonitorInfoW, MONITOR_DEFAULTTONEAREST, MONITORINFO, MonitorFromWindow};
use windows::Win32::System::Threading::{GetCurrentThread, SetThreadPriority, THREAD_PRIORITY_HIGHEST};
use windows::Win32::UI::Accessibility::{HWINEVENTHOOK, SetWinEventHook};
use windows::Win32::UI::WindowsAndMessaging::*;
use windows::core::{PCWSTR, w};

const MARK: PCWSTR = w!("rfgenie.veiled");

/// Whether new windows get an effect.
pub static ON: AtomicBool = AtomicBool::new(false);
/// Whether dialogs do.
pub static DIALOGS: AtomicBool = AtomicBool::new(false);
/// What is on the screens where new windows are about to appear.
static BEHIND: Mutex<Vec<Behind>> = Mutex::new(Vec::new());
static VEILED: Mutex<Vec<isize>> = Mutex::new(Vec::new());

/// A thread of its own: the main one may be waiting for the screen.
pub fn start() {
    std::thread::spawn(|| unsafe {
        let _ = SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_HIGHEST);
        let flags = WINEVENT_OUTOFCONTEXT | WINEVENT_SKIPOWNPROCESS;
        let _ = SetWinEventHook(EVENT_OBJECT_CREATE, EVENT_OBJECT_CREATE, None, Some(on_create), 0, 0, flags);
        let mut msg = MSG::default();
        while GetMessageW(&mut msg, None, 0, 0).as_bool() {
            DispatchMessageW(&msg);
        }
    });
}

unsafe extern "system" fn on_create(_: HWINEVENTHOOK, _: u32, hwnd: HWND, object: i32, child: i32, _: u32, _: u32) {
    if object != OBJID_WINDOW.0 || child != 0 || !ON.load(Relaxed) || !candidate(hwnd) {
        return;
    }
    let h = hwnd.0 as isize;
    let mut veiled = VEILED.lock().unwrap();
    if !veiled.contains(&h) {
        veiled.push(h);
        std::thread::spawn(move || lay(h));
        std::thread::spawn(move || look(h));
    }
}

/// A monitor's picture from just before the window was shown.
pub struct Behind {
    hwnd: isize,
    taken: Instant,
    pub monitor: RECT,
    pub pixels: Vec<u32>,
}

/// (a few windows are made at once by some programs, and never shown)
const PICTURES: usize = 2;
const FRESH: Duration = Duration::from_secs(1);

fn look(h: isize) {
    let hwnd = HWND(h as _);
    let mut m = MONITORINFO { cbSize: size_of::<MONITORINFO>() as u32, ..Default::default() };
    if unsafe { GetMonitorInfoW(MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST), &mut m) }.as_bool()
        && let Ok(pixels) = crate::gpu::grab(m.rcMonitor)
        // (or it is in the picture itself)
        && (!unsafe { IsWindowVisible(hwnd) }.as_bool() || crate::cloaked(hwnd) != 0)
    {
        let mut all = BEHIND.lock().unwrap();
        if all.len() == PICTURES {
            all.remove(0);
        }
        all.push(Behind { hwnd: h, taken: Instant::now(), monitor: m.rcMonitor, pixels });
    }
}

pub fn behind(hwnd: HWND) -> Option<Behind> {
    let mut all = BEHIND.lock().unwrap();
    let i = all.iter().position(|b| b.hwnd == hwnd.0 as isize)?;
    Some(all.remove(i)).filter(|b| b.taken.elapsed() < FRESH)
}

/// Pictures nobody came for (8 MB each).
pub fn forget() {
    BEHIND.lock().unwrap().retain(|b| b.taken.elapsed() < FRESH);
}

/// An app's window that is not there yet, with nothing see-through of its own. (Store apps' frames are made ahead and shown otherwise.)
fn candidate(hwnd: HWND) -> bool {
    unsafe {
        let (style, ex) = (GetWindowLongW(hwnd, GWL_STYLE) as u32, GetWindowLongW(hwnd, GWL_EXSTYLE) as u32);
        style & (WS_THICKFRAME.0 | WS_MINIMIZEBOX.0) != 0
            && style & WS_CHILD.0 == 0
            && ex & (WS_EX_LAYERED.0 | WS_EX_TOOLWINDOW.0 | WS_EX_NOACTIVATE.0) == 0
            && !IsWindowVisible(hwnd).as_bool()
            && match crate::dock::class_of(hwnd).as_str() {
                "ApplicationFrameWindow" => false,
                "#32770" => DIALOGS.load(Relaxed),
                _ => DIALOGS.load(Relaxed) || !GetWindow(hwnd, GW_OWNER).is_ok_and(|o| !o.is_invalid()),
            }
    }
}

fn lay(h: isize) {
    let hwnd = HWND(h as _);
    unsafe {
        let _ = SetPropW(hwnd, MARK, Some(HANDLE(1 as _)));
        // (waits for the window's program)
        SetWindowLongPtrW(hwnd, GWL_EXSTYLE, GetWindowLongPtrW(hwnd, GWL_EXSTYLE) | WS_EX_LAYERED.0 as isize);
        let wanted = VEILED.lock().unwrap();
        if wanted.contains(&h) {
            let _ = SetLayeredWindowAttributes(hwnd, COLORREF(0), 0, LWA_ALPHA);
            return;
        }
        let _ = SetLayeredWindowAttributes(hwnd, COLORREF(0), 255, LWA_ALPHA);
    }
    strip(h);
}

pub fn on(hwnd: HWND) -> bool {
    VEILED.lock().unwrap().contains(&(hwnd.0 as isize))
}

/// Whether the window really is unseen by now.
pub fn hides(hwnd: HWND) -> bool {
    on(hwnd) && alpha(hwnd) == Some(0)
}

pub fn lift(hwnd: HWND) {
    let h = hwnd.0 as isize;
    let mut veiled = VEILED.lock().unwrap();
    let Some(i) = veiled.iter().position(|v| *v == h) else { return };
    veiled.swap_remove(i);
    show(hwnd);
    std::thread::spawn(move || strip(h));
}

fn alpha(hwnd: HWND) -> Option<u8> {
    let (mut alpha, mut flags) = (0, Default::default());
    unsafe { GetLayeredWindowAttributes(hwnd, None, Some(&mut alpha), Some(&mut flags)) }.ok()?;
    (flags == LWA_ALPHA).then_some(alpha)
}

/// (if the program has made its window see-through itself since, that stays)
fn show(hwnd: HWND) {
    if alpha(hwnd) == Some(0) {
        let _ = unsafe { SetLayeredWindowAttributes(hwnd, COLORREF(0), 255, LWA_ALPHA) };
    }
}

/// The window is again as its program made it.
fn strip(h: isize) {
    let hwnd = HWND(h as _);
    unsafe {
        if alpha(hwnd) == Some(255) {
            SetWindowLongPtrW(hwnd, GWL_EXSTYLE, GetWindowLongPtrW(hwnd, GWL_EXSTYLE) & !(WS_EX_LAYERED.0 as isize));
        }
        let _ = RemovePropW(hwnd, MARK);
    }
}

/// Shows whatever this run or an earlier one left unseen.
pub fn rescue() {
    ON.store(false, Relaxed);
    VEILED.lock().unwrap().clear();
    for hwnd in crate::dock::windows() {
        if !unsafe { GetPropW(hwnd, MARK) }.is_invalid() {
            show(hwnd);
            let h = hwnd.0 as isize;
            std::thread::spawn(move || strip(h));
        }
    }
}
