//! Keeps another program's window out of sight while its picture comes back. Windows lets a program do that only to its own windows,
//! so the shell is asked, the way virtual desktops do it (`IApplicationView::SetCloak`, undocumented; tiling managers use it too).
//! Where that fails the window just comes back without the effect.
//!
//! A window must never stay hidden: it is shown again when its [`Cloak`] is dropped, and it carries a mark so that the next start
//! can show one that was left behind by a program that was killed.

use std::cell::RefCell;
use std::ffi::c_void;
use windows::Win32::Foundation::{HANDLE, HWND};
use windows::Win32::System::Com::{CLSCTX_LOCAL_SERVER, CoCreateInstance, IServiceProvider};
use windows::Win32::UI::WindowsAndMessaging::{GetPropW, RemovePropW, SetPropW};
use windows::core::{GUID, HRESULT, IUnknown, Interface, PCWSTR, Result, w};

const IMMERSIVE_SHELL: GUID = GUID::from_u128(0xc2f03a33_21f5_47fa_b4bb_156362a2f239);
const VIEWS: GUID = GUID::from_u128(0x1841c6d7_4f9d_42c0_af41_8747538f10e5);
const VIEW: GUID = GUID::from_u128(0x372e1d3b_38d3_42e4_a15b_8ab2b178f513);
const MARK: PCWSTR = w!("rfgenie.cloaked");

thread_local!(static SHELL: RefCell<Option<IUnknown>> = const { RefCell::new(None) });

/// The method at `slot` of a COM object's table.
unsafe fn method(object: &IUnknown, slot: usize) -> *const c_void {
    unsafe { *(*object.as_raw().cast::<*const *const c_void>()).add(slot) }
}

fn views() -> Result<IUnknown> {
    unsafe {
        let shell: IServiceProvider = CoCreateInstance(&IMMERSIVE_SHELL, None, CLSCTX_LOCAL_SERVER)?;
        let mut out = std::ptr::null_mut();
        (Interface::vtable(&shell).QueryService)(shell.as_raw(), &VIEWS, &VIEWS, &mut out).ok()?;
        Ok(IUnknown::from_raw(out))
    }
}

fn set(hwnd: HWND, hidden: bool) -> Result<()> {
    let attempt = |views: &IUnknown| unsafe {
        // IApplicationViewCollection::GetViewForHwnd
        let find: extern "system" fn(*mut c_void, HWND, *mut *mut c_void) -> HRESULT = std::mem::transmute(method(views, 6));
        let mut raw = std::ptr::null_mut();
        find(views.as_raw(), hwnd, &mut raw).ok()?;
        let found = IUnknown::from_raw(raw);
        // (asked for by its id, so that a Windows with another interface refuses instead of running some other method)
        let mut raw = std::ptr::null_mut();
        found.query(&VIEW, &mut raw).ok()?;
        let view = IUnknown::from_raw(raw);
        // IApplicationView::SetCloak
        let cloak: extern "system" fn(*mut c_void, u32, i32) -> HRESULT = std::mem::transmute(method(&view, 12));
        cloak(view.as_raw(), 1, if hidden { 2 } else { 0 }).ok()
    };
    SHELL.with_borrow_mut(|shell| {
        if let Some(v) = shell
            && attempt(v).is_ok()
        {
            return Ok(());
        }
        // the first time, or Explorer was started anew
        let v = views()?;
        let done = attempt(&v);
        *shell = Some(v);
        done
    })
}

pub struct Cloak(HWND);

impl Cloak {
    pub fn new(hwnd: HWND) -> Result<Cloak> {
        unsafe { SetPropW(hwnd, MARK, Some(HANDLE(1 as _)))? };
        // (dropped, and so undone, when it fails)
        let cloak = Cloak(hwnd);
        set(hwnd, true)?;
        Ok(cloak)
    }

    /// Hides it again: the shell shows a new window once more when it first takes note of it.
    pub fn again(&self) {
        let _ = set(self.0, true);
    }
}

impl Drop for Cloak {
    fn drop(&mut self) {
        if set(self.0, false).is_ok() {
            let _ = unsafe { RemovePropW(self.0, MARK) };
        }
    }
}

/// Shows the windows an earlier run left hidden. Also makes the shell's object, so that the first effect does not wait for it.
pub fn rescue() {
    crate::veil::rescue();
    for hwnd in crate::dock::windows() {
        if !unsafe { GetPropW(hwnd, MARK) }.is_invalid() {
            drop(Cloak(hwnd));
        }
    }
    if let Ok(v) = views() {
        SHELL.set(Some(v));
    }
}
