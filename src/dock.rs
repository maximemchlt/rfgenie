//! Where an app's icon stands in the rustyfiles dock. The dock tells nobody, but its middle island is a window that can be measured
//! (also while it is hidden) and its layout is fixed: padding, then the pins, the other running apps, a separator and the places.
//!
//! shortcut: a dock at the bottom of one monitor, without a divider or left pins; read `dock_position` when another is wanted.

use crate::genie::Target;
use std::path::PathBuf;
use windows::Win32::Graphics::Dwm::{DWM_CLOAKED_APP, DWMWA_CLOAKED, DwmGetWindowAttribute};
use windows::Win32::Foundation::{CloseHandle, HWND, LPARAM, RECT};
use windows::Win32::Graphics::Gdi::*;
use windows::Win32::Storage::EnhancedStorage::PKEY_AppUserModel_ID;
use windows::Win32::Storage::Packaging::Appx::GetApplicationUserModelId;
use windows::Win32::System::Threading::*;
use windows::Win32::UI::HiDpi::GetDpiForWindow;
use windows::Win32::UI::Shell::PropertiesSystem::{IPropertyStore, SHGetPropertyStoreForWindow};
use windows::Win32::UI::WindowsAndMessaging::*;
use windows::core::{BOOL, PWSTR};

// rustyfiles 1.3.4, crates/rf-win/src/dock/layout.rs (logical px)
const ICON: f32 = 44.0;
const GAP: f32 = 10.0;
const PADDING: f32 = 12.0;
const SEPARATOR: f32 = 1.0;
const HEIGHT: f32 = 72.0;

/// An app: its AppUserModelID and its program, lower case.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct App {
    pub id: Option<String>,
    pub exe: Option<String>,
}

impl App {
    /// The program's name, as in a profile: `brave` for `brave.exe`.
    pub fn name(&self) -> String {
        let exe = self.exe.as_deref().unwrap_or_default();
        exe.rsplit('\\').next().unwrap_or_default().trim_end_matches(".exe").to_string()
    }
    fn packaged(&self) -> bool {
        self.id.as_deref().is_some_and(|i| i.contains('!'))
    }
    fn matches(&self, other: &App) -> bool {
        if self.id.is_some() && self.id == other.id {
            return true;
        }
        // a site installed from a browser runs the browser's program and is another app
        let site = |a: &App| a.id.as_deref().is_some_and(|i| i.contains("_crx_"));
        !self.packaged() && !other.packaged() && !site(self) && !site(other) && self.exe.is_some() && self.exe == other.exe
    }
}

pub fn app_of(hwnd: HWND) -> App {
    unsafe {
        let mut app = App::default();
        if let Ok(store) = SHGetPropertyStoreForWindow::<IPropertyStore>(hwnd)
            && let Ok(v) = store.GetValue(&PKEY_AppUserModel_ID)
        {
            app.id = Some(v.to_string().to_lowercase()).filter(|s| !s.is_empty());
        }
        let mut pid = 0;
        GetWindowThreadProcessId(hwnd, Some(&mut pid));
        if let Ok(p) = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, pid) {
            let mut buf = [0u16; 1024];
            let mut len = buf.len() as u32;
            if QueryFullProcessImageNameW(p, PROCESS_NAME_WIN32, PWSTR(buf.as_mut_ptr()), &mut len).is_ok() {
                app.exe = Some(String::from_utf16_lossy(&buf[..len as usize]).to_lowercase());
            }
            let mut len = buf.len() as u32;
            if app.id.is_none() && GetApplicationUserModelId(p, &mut len, Some(PWSTR(buf.as_mut_ptr()))).is_ok() && len > 1 {
                app.id = Some(String::from_utf16_lossy(&buf[..len as usize - 1]).to_lowercase());
            }
            let _ = CloseHandle(p);
        }
        app
    }
}

/// Whether a window of an app is one of its dialogs. `None`: it is neither (a menu, a tooltip, the desktop…).
///
/// (a window that its own program still keeps out of sight counts: browsers do so until the first page is drawn)
pub fn is_dialog(hwnd: HWND) -> Option<bool> {
    if app_window(hwnd, DWM_CLOAKED_APP) {
        return Some(class_of(hwnd) == "#32770");
    }
    let owned = unsafe { GetWindow(hwnd, GW_OWNER) }.is_ok_and(|o| !o.is_invalid());
    let caption = unsafe { GetWindowLongW(hwnd, GWL_STYLE) } as u32 & WS_CAPTION.0 == WS_CAPTION.0;
    let tool = unsafe { GetWindowLongW(hwnd, GWL_EXSTYLE) } as u32 & (WS_EX_TOOLWINDOW.0 | WS_EX_NOACTIVATE.0) != 0;
    (owned && caption && !tool && unsafe { IsWindowVisible(hwnd) }.as_bool()).then_some(true)
}

/// The window that shows the wallpaper and the icons on it.
pub fn desktop() -> Option<HWND> {
    unsafe { FindWindowW(windows::core::w!("Progman"), None) }.ok()
}

/// A window the taskbar would show.
pub fn is_app_window(hwnd: HWND) -> bool {
    app_window(hwnd, 0)
}

fn app_window(hwnd: HWND, may_be_cloaked: u32) -> bool {
    unsafe {
        let ex = GetWindowLongW(hwnd, GWL_EXSTYLE) as u32;
        let mut cloaked = 0u32;
        let _ = DwmGetWindowAttribute(hwnd, DWMWA_CLOAKED, (&raw mut cloaked).cast(), 4);
        let owned = GetWindow(hwnd, GW_OWNER).is_ok_and(|o| !o.is_invalid());
        IsWindowVisible(hwnd).as_bool()
            && cloaked & !may_be_cloaked == 0
            && ex & (WS_EX_TOOLWINDOW.0 | WS_EX_NOACTIVATE.0) == 0
            && (!owned || ex & WS_EX_APPWINDOW.0 != 0)
            && !matches!(class_of(hwnd).as_str(), "Progman" | "WorkerW" | "Shell_TrayWnd")
    }
}

pub fn class_of(hwnd: HWND) -> String {
    let mut buf = [0u16; 128];
    let n = unsafe { GetClassNameW(hwnd, &mut buf) };
    String::from_utf16_lossy(&buf[..n as usize])
}

pub fn windows() -> Vec<HWND> {
    unsafe extern "system" fn add(h: HWND, l: LPARAM) -> BOOL {
        unsafe { (*(l.0 as *mut Vec<HWND>)).push(h) };
        true.into()
    }
    let mut all: Vec<HWND> = Vec::new();
    let _ = unsafe { EnumWindows(Some(add), LPARAM((&raw mut all) as isize)) };
    all
}

fn config(file: &str) -> Option<String> {
    std::fs::read_to_string(PathBuf::from(std::env::var_os("APPDATA")?).join("rustyfiles").join(file)).ok()
}

fn pins(json: &str) -> Vec<App> {
    let text = |v: &serde_json::Value| v.as_str().map(str::to_lowercase);
    serde_json::from_str::<serde_json::Value>(json)
        .ok()
        .and_then(|v| v["pins"].as_array().cloned())
        .unwrap_or_default()
        .iter()
        .map(|p| App { id: text(&p["aumid"]), exe: text(&p["exe"]) })
        .collect()
}

fn setting<'a>(toml: &'a str, name: &str) -> Option<&'a str> {
    toml.lines().find_map(|l| l.strip_prefix(name)?.trim_start().strip_prefix('=').map(str::trim))
}

/// Whether minimized windows fly to the dock already: that is Windows' own animation, which rustyfiles points at the icon (from 1.1.6 on,
/// on unless it is turned off). Two at once would be one too many.
pub fn has_flight() -> bool {
    let mut windows = ANIMATIONINFO { cbSize: size_of::<ANIMATIONINFO>() as u32, ..Default::default() };
    let _ = unsafe { SystemParametersInfoW(SPI_GETANIMATION, windows.cbSize, Some((&raw mut windows).cast()), Default::default()) };
    // (for tests, which leave Windows' settings alone)
    let animates = windows.iMinAnimate != 0 || cfg!(debug_assertions) && std::env::var_os("RFGENIE_ANIMATES").is_some();
    animates && flight_is_on(config("settings.toml").as_deref())
}

fn flight_is_on(toml: Option<&str>) -> bool {
    toml.is_some_and(|t| setting(t, "dock_minimize_flight") != Some("false"))
}

/// The centre of icon `ix` from the middle of the island, logical px, for a glass `width` wide. `None`: no such app icon.
/// The width is only used to count the icons: the pointer on the dock grows them a little.
fn icon_offset(ix: usize, width: f32, places: usize) -> Option<f32> {
    let line = if places > 0 { SEPARATOR + GAP } else { 0.0 };
    let icons = ((width - 2.0 * PADDING - line + GAP) / (ICON + GAP)).round().max(0.0);
    let rest = 2.0 * PADDING + icons * (ICON + GAP) - GAP + line;
    ((ix + places) < icons as usize).then(|| PADDING + ix as f32 * (ICON + GAP) + ICON / 2.0 - rest / 2.0)
}

/// The middle island on `mon`: its window, and its glass in screen px.
fn island(mon: RECT) -> Option<(HWND, RECT)> {
    let centre = (mon.left + mon.right) / 2;
    windows()
        .into_iter()
        .filter(|&h| class_of(h) == "GPUI::Window")
        .filter_map(|h| unsafe {
            let (mut w, mut g) = (RECT::default(), RECT::default());
            GetWindowRect(h, &mut w).ok()?;
            // only the islands have a region that is not a plain box and stand on the edge
            if GetWindowRgnBox(h, &mut g) != COMPLEXREGION || (w.bottom - mon.bottom).abs() > 40 {
                return None;
            }
            Some((h, RECT { left: w.left + g.left, top: w.top + g.top, right: w.left + g.right, bottom: w.top + g.bottom }))
        })
        .filter(|(_, g)| g.left < centre && g.right > centre)
        .min_by_key(|(_, g)| ((g.left + g.right) / 2 - centre).abs())
}

/// The running apps in the order they were first seen in, which is the dock's order for the ones not pinned.
#[derive(Default)]
pub struct Running(Vec<App>);

impl Running {
    /// Call it while the window that will go is still there.
    pub fn refresh(&mut self) {
        let now: Vec<App> = windows().into_iter().filter(|&h| is_app_window(h)).map(app_of).collect();
        self.0.retain(|a| now.iter().any(|n| n.matches(a)));
        for n in now {
            if !self.0.iter().any(|a| a.matches(&n)) {
                self.0.push(n);
            }
        }
    }

    pub fn target(&self, app: &App, mon: RECT) -> Target {
        let centre = (mon.left + mon.right) as f32 / 2.0;
        let Some((hwnd, glass)) = island(mon) else {
            return Target { x: centre, y: mon.bottom as f32 - 8.0, w: 48.0 };
        };
        let toml = config("settings.toml").unwrap_or_default();
        let size = setting(&toml, "dock_size").and_then(|s| s.parse::<f32>().ok()).unwrap_or(1.0);
        let unit = unsafe { GetDpiForWindow(hwnd) } as f32 / 96.0 * size;
        let places = if setting(&toml, "dock_hide_places") == Some("true") { 0 } else { 2 };
        let pins = pins(&config("dock-pins.json").unwrap_or_default());
        let ix = pins.iter().position(|p| p.matches(app)).or_else(|| {
            let loose = self.0.iter().filter(|a| !pins.iter().any(|p| p.matches(a)));
            loose.clone().position(|a| a.matches(app)).map(|i| pins.len() + i)
        });
        let offset = ix.and_then(|i| icon_offset(i, (glass.right - glass.left - 2) as f32 / unit, places)).unwrap_or(0.0);
        let middle = (glass.left + glass.right) as f32 / 2.0;
        Target { x: middle + offset * unit, y: (glass.bottom - 1) as f32 - HEIGHT / 2.0 * unit, w: ICON * unit }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn icons_stand_where_the_real_dock_has_them() {
        // measured: region 431 px wide at 0.9375, 6 pins + 2 places
        let width = 429.0 / 0.9375;
        assert_eq!(icon_offset(0, width, 2), Some(PADDING + 22.0 - 457.0 / 2.0));
        assert_eq!(icon_offset(5, width, 2).unwrap() - icon_offset(0, width, 2).unwrap(), 5.0 * 54.0);
        assert_eq!(icon_offset(6, width, 2), None, "the recycle bin is not an app");
        assert_eq!(icon_offset(0, width + 20.0, 2), icon_offset(0, width, 2), "grown under the pointer");
        assert_eq!(icon_offset(0, 0.0, 2), None);
    }

    #[test]
    fn the_docks_own_flight_is_seen() {
        assert!(flight_is_on(Some("dock_size = 1.0\ndock_minimize_flight = true\n")));
        assert!(!flight_is_on(Some("dock_minimize_flight = false\r\ndock_size = 1.0")));
        assert!(flight_is_on(Some("dock_size = 1.0")), "on where nothing is said");
        assert!(!flight_is_on(None), "no rustyfiles");
    }

    #[test]
    fn apps_find_their_pin() {
        let p = pins(r#"{"pins":[{"aumid":"brave","exe":"c:\\b\\brave.exe"},{"aumid":"Claude_x!Claude","exe":null}]}"#);
        let app = |id: Option<&str>, exe: &str| App { id: id.map(Into::into), exe: Some(exe.into()) };
        assert!(p[0].matches(&app(Some("brave.other"), "c:\\b\\brave.exe")));
        assert!(!p[0].matches(&app(Some("brave._crx_abc"), "c:\\b\\brave.exe")));
        assert!(p[1].matches(&app(Some("claude_x!claude"), "c:\\c\\claude.exe")));
        assert!(!p[1].matches(&app(None, "c:\\c\\claude.exe")));
        assert!(pins("not json").is_empty());
        assert_eq!(setting("dock_size_x = 3\ndock_size = 0.75", "dock_size"), Some("0.75"));
    }
}
