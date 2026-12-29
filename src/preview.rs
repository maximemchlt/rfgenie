//! The window that shows an effect when it is closed, as in Burn My Windows. It says which one with a property on itself, which the
//! program in the background reads.

use crate::config;
use windows::Win32::Foundation::*;
use windows::Win32::Graphics::Gdi::*;
use windows::Win32::System::LibraryLoader::GetModuleHandleW;
use windows::Win32::UI::HiDpi::*;
use windows::Win32::UI::WindowsAndMessaging::*;
use windows::core::{HSTRING, PCWSTR, Result, w};

const MARK: PCWSTR = w!("rfgenie.preview");

/// (one more than the effect's number: a property cannot be 0)
pub fn effect_of(hwnd: HWND) -> Option<usize> {
    let mark = unsafe { GetPropW(hwnd, MARK) }.0 as usize;
    mark.checked_sub(1).filter(|&e| e < config::effects().len())
}

unsafe extern "system" fn proc(h: HWND, m: u32, wp: WPARAM, lp: LPARAM) -> LRESULT {
    unsafe {
        match m {
            WM_PAINT => {
                let mut ps = PAINTSTRUCT::default();
                let dc = BeginPaint(h, &mut ps);
                let mut r = RECT::default();
                let _ = GetClientRect(h, &mut r);
                let dark = config::dark();
                let (back, ink) = if dark { (0x0024_2424, 0x00ff_ffff) } else { (0x00fa_fafa, 0x0033_3333) };
                let brush = CreateSolidBrush(COLORREF(back));
                FillRect(dc, &r, brush);
                let _ = DeleteObject(brush.into());
                let px = |v: i32| v * GetDpiForWindow(h) as i32 / 96;
                SetBkMode(dc, TRANSPARENT);
                SetTextColor(dc, COLORREF(ink));
                let write = |text: &str, face: PCWSTR, size: i32, weight: i32, top: i32| {
                    let font = CreateFontW(-px(size), 0, 0, 0, weight, 0, 0, 0, DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY, 0, face);
                    let old = SelectObject(dc, font.into());
                    let mut at = RECT { left: r.left + px(50), top: r.bottom / 2 + px(top), right: r.right - px(50), bottom: r.bottom };
                    DrawTextW(dc, &mut text.encode_utf16().collect::<Vec<_>>(), &mut at, DT_CENTER | DT_WORDBREAK);
                    SelectObject(dc, old);
                    let _ = DeleteObject(font.into());
                };
                // (a flame)
                write("\u{ECAD}", w!("Segoe Fluent Icons"), 96, 400, -140);
                let face = if config::korean() { w!("Malgun Gothic") } else { w!("Segoe UI") };
                write(config::tr("Close this window to preview the effect!"), face, 26, 700, 0);
                let _ = EndPaint(h, &ps);
            }
            WM_KEYDOWN if wp.0 == 0x1b => return SendMessageW(h, WM_CLOSE, None, None),
            WM_DESTROY => PostQuitMessage(0),
            _ => return DefWindowProcW(h, m, wp, lp),
        }
        LRESULT(0)
    }
}

pub fn run(effect: usize) -> Result<()> {
    unsafe {
        let _ = SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
        let class = WNDCLASSW { lpfnWndProc: Some(proc), hInstance: GetModuleHandleW(None)?.into(), lpszClassName: w!("rfgenie.Preview"), hCursor: LoadCursorW(None, IDC_ARROW)?, ..Default::default() };
        RegisterClassW(&class);
        let px = |v: i32| v * GetDpiForSystem() as i32 / 96;
        let (width, height) = (px(800), px(450));
        let (x, y) = ((GetSystemMetrics(SM_CXSCREEN) - width) / 2, (GetSystemMetrics(SM_CYSCREEN) - height) / 2);
        let title = HSTRING::from(format!("{} {}", config::tr("Preview of"), config::tr(config::effects()[effect]["label"].as_str().unwrap_or_default())));
        let h = CreateWindowExW(WINDOW_EX_STYLE(0), class.lpszClassName, &title, WS_OVERLAPPEDWINDOW, x, y, width, height, None, None, Some(class.hInstance), None)?;
        crate::ui::dark_title(h);
        // (before it is shown: it is already read then)
        SetPropW(h, MARK, Some(HANDLE((effect + 1) as _)))?;
        let _ = ShowWindow(h, SW_SHOW);
        let _ = SetForegroundWindow(h);
        let mut msg = MSG::default();
        while GetMessageW(&mut msg, None, 0, 0).as_bool() {
            let _ = TranslateMessage(&msg);
            DispatchMessageW(&msg);
        }
        Ok(())
    }
}
