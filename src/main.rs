//! rfgenie: animations for windows beside the rustyfiles dock: macOS' genie and the effects of GNOME's "Burn My Windows" when a window
//! is minimized or closed, and the way back when it returns.
//!
//! HOW. A closed window can no longer be pictured, so the window in front is captured while it is open. When Windows says that it
//! was minimized, hidden or destroyed, its last picture is played on a see-through overlay. The picture is kept for the way back.
//! The settings window and the previews are processes of their own (the same program): closed, they cost nothing.
#![windows_subsystem = "windows"]

mod cloak;
mod config;
mod dock;
mod effects;
mod genie;
mod gpu;
mod preview;
mod setup;
mod ui;

use cloak::Cloak;
use config::{GENIE, Moment, Store};
use effects::Scene;
use gpu::{Capture, Flight, Gpu};
use std::cell::RefCell;
use std::collections::HashSet;
use std::sync::atomic::{AtomicU32, Ordering::Relaxed};
use std::time::{Duration, Instant};
use windows::Win32::Foundation::*;
use windows::Win32::Graphics::Dwm::*;
use windows::Win32::Graphics::Direct3D11::ID3D11ShaderResourceView;
use windows::Win32::Graphics::Gdi::*;
use windows::Win32::System::Threading::*;
use windows::Win32::System::WinRT::{RO_INIT_MULTITHREADED, RoInitialize};
use windows::Win32::UI::Accessibility::{HWINEVENTHOOK, SetWinEventHook};
use windows::Win32::UI::HiDpi::{DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2, GetDpiForWindow, SetProcessDpiAwarenessContext};
use windows::Win32::UI::WindowsAndMessaging::*;
use windows::core::{Result, w};

/// Windows whose last picture is kept (some 8 MB of graphics memory each).
const KEPT: usize = 4;
/// Minimized or hidden windows that can come back with the effect (as much memory each, and a third for the smaller versions).
const AWAY: usize = 8;
/// The picture stays this long over a window that is back, until the window itself is on the screen.
const OVERLAP: Duration = Duration::from_millis(50);
/// What a new window gets to draw itself before its picture is taken, and what it gets at most.
const SETTLE: Duration = Duration::from_millis(120);
const PATIENCE: Duration = Duration::from_millis(500);
/// How long the screen is pictured before an effect that bends what is behind the window: until the window is surely gone from it.
const GLANCE: Duration = Duration::from_millis(45);
const GLANCE_MOST: Duration = Duration::from_millis(250);

const BACKGROUND: &str = "--background";
const LATER: &str = "--later";

thread_local!(static EVENTS: RefCell<Vec<(u32, HWND)>> = const { RefCell::new(Vec::new()) });

unsafe extern "system" fn on_event(_: HWINEVENTHOOK, event: u32, hwnd: HWND, object: i32, child: i32, _: u32, _: u32) {
    if object == OBJID_WINDOW.0 && child == 0 {
        EVENTS.with_borrow_mut(|g| g.push((event, hwnd)));
    }
}

/// Where a window is: its visible frame, its monitor and how large a logical px is there.
#[derive(Clone, Copy)]
struct Place {
    rect: RECT,
    monitor: RECT,
    handle: HMONITOR,
    maximized: bool,
    scale: f32,
}

/// What is known of a window apart from its picture.
#[derive(Clone)]
struct About {
    place: Place,
    app: dock::App,
    dialog: bool,
    /// The effect that a preview window asks for.
    preview: Option<usize>,
    /// Its icon, looked up ahead (some ms, which would show as a blink when the window goes) and once a second.
    to: genie::Target,
}

struct Window {
    hwnd: HWND,
    about: About,
    capture: Capture,
    looked: Instant,
}

/// `None` when it is minimized or away.
fn place(hwnd: HWND) -> Option<Place> {
    unsafe {
        if IsIconic(hwnd).as_bool() || !IsWindowVisible(hwnd).as_bool() {
            return None;
        }
        let mut r = RECT::default();
        DwmGetWindowAttribute(hwnd, DWMWA_EXTENDED_FRAME_BOUNDS, (&raw mut r).cast(), size_of::<RECT>() as u32).ok()?;
        let mut m = MONITORINFO { cbSize: size_of::<MONITORINFO>() as u32, ..Default::default() };
        let handle = MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST);
        GetMonitorInfoW(handle, &mut m).ok().ok()?;
        let scale = GetDpiForWindow(hwnd).max(96) as f32 / 96.0;
        (r.right > r.left && r.bottom > r.top).then(|| Place { rect: r, monitor: m.rcMonitor, handle, maximized: IsZoomed(hwnd).as_bool(), scale })
    }
}

/// Neither a game or film in full screen (a capture costs it frames) nor a window that asks not to be pictured.
fn may_capture(hwnd: HWND, p: &Place) -> bool {
    let mut affinity = 0;
    let hidden = unsafe { GetWindowDisplayAffinity(hwnd, &mut affinity) }.is_ok() && affinity != 0;
    let full = p.rect == p.monitor && !p.maximized;
    !hidden && !full
}

/// A window that is minimized or hidden, with how it went.
struct Away {
    hwnd: HWND,
    about: About,
    picture: ID3D11ShaderResourceView,
    effect: usize,
    minimized: bool,
}

/// The pictures of what is behind the window, being taken.
struct Glance {
    since: Instant,
    screen: Capture,
    wall: Option<Capture>,
    profile: usize,
    scene: Scene,
}

struct Playing {
    hwnd: HWND,
    flight: Flight,
    start: Instant,
    length: Duration,
    /// The window comes back.
    back: bool,
    /// The effect starts when these are there.
    glance: Option<Glance>,
    /// The real window is out of sight until then.
    cloak: Option<Cloak>,
    /// When it was in sight again: the shell takes a moment.
    seen: Option<Instant>,
}

/// A new window, out of sight until it has drawn itself.
struct Opening {
    hwnd: HWND,
    since: Instant,
    capture: Capture,
    /// `None` until the shell knows the window, some ms after it is shown.
    cloak: Option<Cloak>,
}

struct State {
    // (before `gpu`: the pictures go before the device)
    playing: Vec<Playing>,
    away: Vec<Away>,
    opening: Vec<Opening>,
    /// Every window that was there already: only a new one opens.
    known: HashSet<isize>,
    /// The last one is in front and captured; the others only keep their last picture.
    windows: Vec<Window>,
    running: dock::Running,
    store: Store,
    gpu: Gpu,
}

impl State {
    fn new() -> Result<State> {
        Ok(State { playing: Vec::new(), away: Vec::new(), opening: Vec::new(), known: dock::windows().iter().map(|h| h.0 as isize).collect(), windows: Vec::new(), running: Default::default(), store: Store::load(), gpu: Gpu::new()? })
    }

    /// Ten times a second: follow the window in front.
    fn tick(&mut self) -> Result<()> {
        // an effect that is on is made ready, one at a time
        let mut on = (0..config::effects().len()).filter(|&e| self.store.profiles.iter().any(|p| p.enabled(e)));
        if let Some(e) = on.find(|&e| !self.gpu.ready(e)) {
            self.gpu.prepare(e)?;
        }
        let front = unsafe { GetForegroundWindow() };
        let Some(place) = place(front) else { return Ok(()) };
        let current = self.windows.last().is_some_and(|w| w.hwnd == front);
        if !may_capture(front, &place) {
            self.windows.retain(|w| w.hwnd != front);
            return Ok(());
        }
        if !current {
            if let Some(w) = self.windows.last_mut() {
                w.capture.poll(&self.gpu)?;
                w.capture.stop();
            }
            let Some(dialog) = dock::is_dialog(front).filter(|d| !d || self.store.dialogs()) else { return Ok(()) };
            self.windows.retain(|w| w.hwnd != front);
            if self.windows.len() == KEPT {
                self.windows.remove(0);
            }
            // (a window that cannot be captured just goes without the effect)
            let Ok(capture) = self.gpu.capture(front) else { return Ok(()) };
            let about = self.about(front, place, dialog);
            self.windows.push(Window { hwnd: front, about, capture, looked: Instant::now() });
        }
        if let Some(w) = self.windows.last_mut() {
            w.capture.poll(&self.gpu)?;
            w.about.place = place;
            if w.looked.elapsed() > Duration::from_secs(1) {
                (w.about.to, w.looked) = (self.running.target(&w.about.app, place.monitor), Instant::now());
            }
        }
        Ok(())
    }

    fn about(&mut self, hwnd: HWND, place: Place, dialog: bool) -> About {
        self.running.refresh();
        let app = dock::app_of(hwnd);
        let to = self.running.target(&app, place.monitor);
        About { place, app, dialog, preview: preview::effect_of(hwnd), to }
    }

    /// Starts the effect for this moment, if there is one: which one it is.
    fn fly(&mut self, hwnd: HWND, about: &About, picture: &ID3D11ShaderResourceView, moment: Moment, like: Option<usize>, cloak: Option<Cloak>) -> Result<Option<usize>> {
        let chosen = match about.preview {
            Some(e) => Some((e, self.store.active)),
            None => self.store.choose(moment, &about.app.name(), about.dialog, like, effects::chance()),
        };
        let Some((effect, at)) = chosen else { return Ok(None) };
        self.gpu.prepare(effect)?;
        let profile = &self.store.profiles[at];
        let back = matches!(moment, Moment::Open | Moment::Restore);
        let length = Duration::from_millis(profile.ms(effect));
        let mut pointer = POINT::default();
        let _ = unsafe { GetCursorPos(&mut pointer) };
        let Place { rect: r, monitor, handle, maximized, scale } = about.place;
        let scene = Scene { window: rect(r), monitor: rect(monitor), maximized, scale, opening: back, seconds: length.as_secs_f32(), pointer: (pointer.x as f32, pointer.y as f32) };
        let mut flight = Flight { effect, picture: picture.clone(), from: rect(r), to: about.to, passes: Vec::new(), screen: None, wall: None };
        let mut glance = None;
        if effects::layered(effect) {
            self.gpu.unseen(true);
            if let Ok(screen) = self.gpu.capture_screen(handle) {
                let wall = effects::wants_wall(effect, profile).then(|| self.gpu.capture(dock::desktop()?).ok()).flatten();
                glance = Some(Glance { since: Instant::now(), screen, wall, profile: at, scene });
            }
        }
        if glance.is_none() && effect != GENIE {
            flight.passes = effects::passes(effect, profile, &scene);
        }
        self.playing.retain(|p| p.hwnd != hwnd);
        self.playing.push(Playing { hwnd, flight, start: Instant::now(), length, back, glance, cloak, seen: None });
        Ok(Some(effect))
    }

    fn gone(&mut self, event: u32, hwnd: HWND) -> Result<()> {
        // (a window hidden and shown again at once has not gone)
        if event == EVENT_OBJECT_HIDE && unsafe { IsWindowVisible(hwnd) }.as_bool() {
            return Ok(());
        }
        if event == EVENT_OBJECT_DESTROY {
            self.away.retain(|a| a.hwnd != hwnd);
            self.known.remove(&(hwnd.0 as isize));
        }
        self.opening.retain(|o| o.hwnd != hwnd);
        let Some(i) = self.windows.iter().position(|w| w.hwnd == hwnd) else { return Ok(()) };
        // its last picture; it is no longer followed
        let mut w = self.windows.remove(i);
        w.capture.poll(&self.gpu)?;
        let Some(picture) = w.capture.picture(&self.gpu, true)? else { return Ok(()) };
        let minimized = event == EVENT_SYSTEM_MINIMIZESTART;
        let effect = self.fly(hwnd, &w.about, &picture, if minimized { Moment::Minimize } else { Moment::Close }, None, None)?;
        if event != EVENT_OBJECT_DESTROY {
            self.away.retain(|a| a.hwnd != hwnd);
            if self.away.len() == AWAY {
                self.away.remove(0);
            }
            // (one without an effect may still have one for the way back)
            self.away.push(Away { hwnd, about: w.about, picture, effect: effect.unwrap_or(usize::MAX), minimized });
        }
        Ok(())
    }

    /// A window was restored or shown.
    fn back(&mut self, hwnd: HWND) -> Result<()> {
        let Some(i) = self.away.iter().position(|a| a.hwnd == hwnd) else {
            self.open(hwnd);
            return Ok(());
        };
        let Some(place) = place(hwnd) else { return Ok(()) };
        let Away { mut about, picture, effect, minimized, .. } = self.away.remove(i);
        if !self.store.reopen {
            return Ok(());
        }
        // (it is on the screen already: every moment counts. Where it cannot be hidden it is simply there)
        let Ok(cloak) = Cloak::new(hwnd) else { return Ok(()) };
        about.place = place;
        self.fly(hwnd, &about, &picture, if minimized { Moment::Restore } else { Moment::Open }, Some(effect), Some(cloak))?;
        Ok(())
    }

    /// A window was shown that is not on its way back: is it a new one?
    fn open(&mut self, hwnd: HWND) {
        let Some(place) = place(hwnd) else { return };
        let Some(dialog) = dock::is_dialog(hwnd).filter(|d| !d || self.store.dialogs()) else { return };
        let frame = if dialog { WS_CAPTION.0 } else { WS_THICKFRAME.0 | WS_MINIMIZEBOX.0 };
        // (a splash picture has none of these)
        let real = unsafe { GetWindowLongW(hwnd, GWL_STYLE) } as u32 & frame != 0;
        if !real || !self.known.insert(hwnd.0 as isize) || !may_capture(hwnd, &place) {
            return;
        }
        // (nothing is hidden for a window that no effect waits for)
        let name = dock::app_of(hwnd).name();
        if preview::effect_of(hwnd).is_none() && !(self.store.open && self.store.choose(Moment::Open, &name, dialog, None, 0.0).is_some()) {
            return;
        }
        let cloak = Cloak::new(hwnd).ok();
        let Ok(capture) = self.gpu.capture(hwnd) else { return };
        self.opening.push(Opening { hwnd, since: Instant::now(), capture, cloak });
    }

    /// Lets the new windows in that have drawn themselves; one that takes too long just appears.
    fn let_in(&mut self) -> Result<()> {
        for i in (0..self.opening.len()).rev() {
            let o = &mut self.opening[i];
            let hidden = cloaked(o.hwnd);
            if !hidden {
                match &o.cloak {
                    Some(c) => c.again(),
                    None => o.cloak = Cloak::new(o.hwnd).ok(),
                }
            }
            o.capture.poll(&self.gpu)?;
            if o.since.elapsed() < SETTLE {
                continue;
            }
            let picture = o.capture.picture(&self.gpu, true)?;
            if (picture.is_none() || !hidden) && o.since.elapsed() < PATIENCE {
                continue;
            }
            let Opening { hwnd, cloak, .. } = self.opening.remove(i);
            if let (true, Some(picture), Some(place)) = (hidden, picture, place(hwnd)) {
                let about = self.about(hwnd, place, dock::is_dialog(hwnd) == Some(true));
                self.fly(hwnd, &about, &picture, Moment::Open, None, cloak)?;
            }
        }
        Ok(())
    }

    /// Starts the effects whose pictures of the screen are there.
    fn glance(&mut self) -> Result<()> {
        for p in &mut self.playing {
            let Some(g) = &mut p.glance else { continue };
            g.screen.poll(&self.gpu)?;
            if let Some(w) = &mut g.wall {
                w.poll(&self.gpu)?;
            }
            let there = g.screen.ready() && g.wall.as_ref().is_none_or(Capture::ready);
            if g.since.elapsed() < if there { GLANCE } else { GLANCE_MOST } {
                continue;
            }
            p.flight.screen = g.screen.picture(&self.gpu, false)?;
            p.flight.wall = g.wall.as_ref().map(|w| w.picture(&self.gpu, false)).transpose()?.flatten();
            // (the settings may have been changed since)
            let profile = self.store.profiles.get(g.profile).unwrap_or(&self.store.profiles[0]);
            p.flight.passes = effects::passes(p.flight.effect, profile, &g.scene);
            p.start = Instant::now();
            p.glance = None;
        }
        if self.playing.iter().all(|p| p.glance.is_none()) {
            self.gpu.unseen(false);
        }
        Ok(())
    }

    /// The next picture of the effects. `false`: nothing moves.
    fn frame(&mut self) -> Result<bool> {
        if self.playing.is_empty() {
            return Ok(false);
        }
        self.glance()?;
        for p in self.playing.iter_mut().filter(|p| p.glance.is_none()) {
            if p.start.elapsed() >= p.length {
                if p.cloak.take().is_some() && unsafe { GetForegroundWindow() } == p.hwnd {
                    // out of sight it was left below the others, although it has the keyboard
                    let flags = SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_ASYNCWINDOWPOS;
                    let _ = unsafe { SetWindowPos(p.hwnd, Some(HWND_TOP), 0, 0, 0, 0, flags) };
                }
                if p.back && p.seen.is_none() && !cloaked(p.hwnd) {
                    p.seen = Some(Instant::now());
                }
            }
        }
        self.playing.retain(|p| {
            if p.glance.is_some() {
                return true;
            }
            let over = p.start.elapsed().saturating_sub(p.length);
            // (a second is for a window that is on another desktop by now, or closed)
            over.is_zero() || p.back && over < Duration::from_secs(1) && p.seen.is_none_or(|s| s.elapsed() < OVERLAP)
        });
        self.gpu.draw(self.playing.iter().map(|p| {
            let t = if p.glance.is_some() { 0.0 } else { (p.start.elapsed().as_secs_f32() / p.length.as_secs_f32()).min(1.0) };
            (&p.flight, t, p.back)
        }))?;
        self.gpu.show(!self.playing.is_empty());
        Ok(true)
    }
}

fn cloaked(hwnd: HWND) -> bool {
    let mut how = 0u32;
    let _ = unsafe { DwmGetWindowAttribute(hwnd, DWMWA_CLOAKED, (&raw mut how).cast(), 4) };
    how != 0
}

fn rect(r: RECT) -> genie::Rect {
    genie::Rect { l: r.left as f32, t: r.top as f32, r: r.right as f32, b: r.bottom as f32 }
}

/// Counts the rounds of the main loop, which a timer keeps going.
static ROUNDS: AtomicU32 = AtomicU32::new(0);

/// Windows' capture service was seen not to answer, with the program waiting for it for good: an effect would stay on the screen and
/// a window out of sight. So a program that makes no round for some seconds shows the windows, starts anew and ends.
fn watch(quit: HANDLE, changed: HANDLE) {
    let (quit, changed) = (quit.0 as isize, changed.0 as isize);
    std::thread::spawn(move || {
        let (mut last, mut still, begun) = (0, 0, Instant::now());
        // (seconds that this thread has lived through: while the computer sleeps neither goes on)
        while still < 6 {
            if unsafe { WaitForSingleObject(HANDLE(quit as _), 1000) } == WAIT_OBJECT_0 {
                std::thread::sleep(Duration::from_secs(2));
                cloak::rescue();
                let _ = unsafe { TerminateProcess(GetCurrentProcess(), 0) };
            }
            let now = ROUNDS.load(Relaxed);
            still = if now == last { still + 1 } else { 0 };
            last = now;
        }
        // (that asks another service, which may not answer either)
        let shown = std::thread::spawn(cloak::rescue);
        std::thread::sleep(Duration::from_secs(1));
        drop(shown);
        // (or the new one would take this one for the running one)
        let _ = unsafe { CloseHandle(HANDLE(changed as _)) };
        if let Ok(exe) = std::env::current_exe() {
            let mut next = std::process::Command::new(exe);
            next.arg(BACKGROUND);
            if begun.elapsed() < Duration::from_secs(60) {
                next.arg(LATER);
            }
            let _ = next.spawn();
        }
        let _ = unsafe { TerminateProcess(GetCurrentProcess(), 1) };
    });
}

fn run(quit: HANDLE, changed: HANDLE) -> Result<()> {
    watch(quit, changed);
    unsafe {
        let _ = SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
        RoInitialize(RO_INIT_MULTITHREADED)?;
        for (from, to) in [(EVENT_SYSTEM_MINIMIZESTART, EVENT_SYSTEM_MINIMIZEEND), (EVENT_OBJECT_DESTROY, EVENT_OBJECT_HIDE)] {
            // (out of context hooks are called from this thread's message loop)
            let _ = SetWinEventHook(from, to, None, Some(on_event), 0, 0, WINEVENT_OUTOFCONTEXT | WINEVENT_SKIPOWNPROCESS);
        }
        cloak::rescue();
        SetTimer(None, 0, 100, None);
    }
    let mut state: Option<State> = None;
    loop {
        ROUNDS.fetch_add(1, Relaxed);
        // (for the test of `watch`)
        #[cfg(debug_assertions)]
        if ROUNDS.load(Relaxed) > 30 && std::env::var_os("RFGENIE_HANG").is_some_and(|f| std::fs::remove_file(f).is_ok()) {
            std::thread::sleep(Duration::from_secs(3600));
        }
        let mut msg = MSG::default();
        while unsafe { PeekMessageW(&mut msg, None, 0, 0, PM_REMOVE) }.as_bool() {
            unsafe { DispatchMessageW(&msg) };
            if msg.message == WM_TIMER {
                if state.as_ref().is_some_and(|s| !s.gpu.healthy()) {
                    state = None;
                }
                // (none after sleep or a driver update until the card is back: asked again at the next tick)
                if state.is_none() {
                    state = State::new().ok();
                }
                if state.as_mut().is_some_and(|s| s.tick().is_err()) {
                    state = None;
                }
            }
        }
        let events = EVENTS.with_borrow_mut(std::mem::take);
        let mut flying = Ok(false);
        if let Some(s) = &mut state {
            flying = (|| {
                for (event, hwnd) in events {
                    match event {
                        EVENT_SYSTEM_MINIMIZEEND | EVENT_OBJECT_SHOW => s.back(hwnd)?,
                        _ => s.gone(event, hwnd)?,
                    }
                }
                s.let_in()?;
                s.frame()
            })();
        }
        let wait = match flying {
            Ok(true) => 0,
            // (a new window is being waited for)
            Ok(false) if state.as_ref().is_some_and(|s| !s.opening.is_empty()) => 3,
            Ok(false) => INFINITE,
            Err(_) => {
                state = None;
                INFINITE
            }
        };
        match unsafe { MsgWaitForMultipleObjects(Some(&[quit, changed]), false, wait, QS_ALLINPUT) }.0 {
            0 => return Ok(()),
            1 => {
                if let Some(s) = &mut state {
                    s.store = Store::load();
                }
            }
            _ => {}
        }
    }
}

fn main() -> Result<()> {
    let arg = |n| std::env::args().nth(n);
    let first = arg(1);
    // auto-reset would leave the next start untouched; a manual one is made anew each time as the last holder is gone
    let quit = unsafe { CreateEventW(None, true, false, w!("Local\\rfgenie-quit"))? };
    ui::speak();
    match first.as_deref() {
        Some("--install") => setup::install(quit),
        Some("--uninstall") => setup::uninstall(quit),
        Some("--preview") => {
            setup::end_with(quit);
            arg(2).and_then(|n| config::index(&n)).map_or(Ok(()), preview::run)
        }
        Some(BACKGROUND) => {
            // (auto-reset, unlike the first)
            let changed = unsafe { CreateEventW(None, false, false, CHANGED)? };
            let running = unsafe { GetLastError() } == ERROR_ALREADY_EXISTS;
            // (the one before hung soon after its start: Windows is given some time)
            let ended = !running && arg(2).as_deref() == Some(LATER) && unsafe { WaitForSingleObject(quit, 300_000) } == WAIT_OBJECT_0;
            if running || ended { Ok(()) } else { run(quit, changed) }
        }
        // (started by the user, or by rustyfiles with arguments of its own: the settings)
        _ => {
            setup::end_with(quit);
            if unsafe { OpenEventW(EVENT_MODIFY_STATE, false, CHANGED) }.map(|h| unsafe { CloseHandle(h) }).is_err() {
                let _ = std::process::Command::new(std::env::current_exe()?).arg(BACKGROUND).spawn();
            }
            setup::follow_update();
            ui::run();
            Ok(())
        }
    }
}

/// Set when the settings were saved. Only the program in the background holds it.
pub const CHANGED: windows::core::PCWSTR = w!("Local\\rfgenie-changed");
