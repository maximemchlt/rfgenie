//! `--install` and `--uninstall`: a copy in %LOCALAPPDATA%\rfgenie a start with Windows and a shortcut in the Start menu
//! that opens the settings, and nothing else.

use std::path::{Path, PathBuf};
use std::process::Command;
use std::time::Duration;
use windows::Win32::Foundation::{CloseHandle, HANDLE};
use windows::Win32::System::Registry::*;
use windows::Win32::System::Threading::{INFINITE, SetEvent, WaitForSingleObject};
use windows::Win32::System::Com::*;
use windows::Win32::UI::Shell::{IShellLinkW, ShellLink};
use windows::core::{HSTRING, Interface, Result, w};

const RUN: windows::core::PCWSTR = w!(r"Software\Microsoft\Windows\CurrentVersion\Run");
const NAME: windows::core::PCWSTR = w!("rfgenie");

fn folder() -> PathBuf {
    PathBuf::from(std::env::var_os("LOCALAPPDATA").expect("LOCALAPPDATA")).join("rfgenie")
}

fn link() -> PathBuf {
    PathBuf::from(std::env::var_os("APPDATA").expect("APPDATA")).join(r"Microsoft\Windows\Start Menu\Programs\rfgenie.lnk")
}

/// What Windows starts at sign-in, if the user wants that.
pub fn started_with_windows() -> Option<PathBuf> {
    let mut text = [0u16; 1024];
    let mut size = size_of_val(&text) as u32;
    unsafe { RegGetValueW(HKEY_CURRENT_USER, RUN, NAME, RRF_RT_REG_SZ, None, Some(text.as_mut_ptr().cast()), Some(&mut size)) }.ok().ok()?;
    let command = String::from_utf16_lossy(text.split(|c| *c == 0).next()?);
    Some(command.strip_prefix('"')?.split('"').next()?.into())
}

pub fn start_with_windows(exe: Option<&Path>) -> Result<()> {
    let Some(exe) = exe else { return unsafe { RegDeleteKeyValueW(HKEY_CURRENT_USER, RUN, NAME) }.ok() };
    let command = HSTRING::from(format!("\"{}\" --background", exe.display()));
    let size = (command.len() as u32 + 1) * 2;
    unsafe { RegSetKeyValueW(HKEY_CURRENT_USER, RUN, NAME, REG_SZ.0, Some(command.as_ptr().cast()), size) }.ok()
}

/// rustyfiles puts each version into a folder of its own and removes the one before: a start with Windows moves along.
pub fn follow_update() {
    if started_with_windows().is_some_and(|p| !p.exists())
        && let Ok(exe) = std::env::current_exe()
    {
        let _ = start_with_windows(Some(&exe));
    }
}

fn shortcut(exe: &Path) -> Result<()> {
    unsafe {
        CoInitializeEx(None, COINIT_APARTMENTTHREADED).ok()?;
        let l: IShellLinkW = CoCreateInstance(&ShellLink, None, CLSCTX_INPROC_SERVER)?;
        l.SetPath(&HSTRING::from(exe))?;
        l.SetDescription(&HSTRING::from(crate::config::tr("Settings of the window animations")))?;
        l.cast::<IPersistFile>()?.Save(&HSTRING::from(link().as_path()), true)
    }
}

/// Asks the running one to end. The event is let go so that the next start is the first one again.
fn stop(quit: HANDLE) -> Result<()> {
    unsafe {
        SetEvent(quit)?;
        std::thread::sleep(Duration::from_millis(1000));
        CloseHandle(quit)
    }
}

/// A settings or preview window goes when the program is replaced or removed: its file could not be otherwise.
pub fn end_with(quit: HANDLE) {
    let quit = quit.0 as isize;
    std::thread::spawn(move || {
        unsafe { WaitForSingleObject(HANDLE(quit as _), INFINITE) };
        std::process::exit(0);
    });
}

pub fn install(quit: HANDLE) -> Result<()> {
    stop(quit)?;
    let exe = folder().join("rfgenie.exe");
    std::fs::create_dir_all(folder())?;
    std::fs::copy(std::env::current_exe()?, &exe)?;
    start_with_windows(Some(&exe))?;
    shortcut(&exe)?;
    Command::new(exe).arg("--background").spawn()?;
    Ok(())
}

pub fn uninstall(quit: HANDLE) -> Result<()> {
    stop(quit)?;
    let _ = start_with_windows(None);
    let _ = std::fs::remove_file(link());
    let settings = crate::config::file();
    let _ = std::fs::remove_file(&settings);
    // (only when nothing else is in it)
    let _ = settings.parent().map(std::fs::remove_dir);
    // a running program cannot delete itself: only its own file and the folder, if that is then empty
    let dir = folder();
    // (as an add-on it was never there: rustyfiles removes its own folder)
    if !dir.exists() {
        return Ok(());
    }
    let script = format!("ping -n 3 127.0.0.1 >nul & del \"{0}\\rfgenie.exe\" & rmdir \"{0}\"", dir.display());
    use std::os::windows::process::CommandExt;
    const CREATE_NO_WINDOW: u32 = 0x0800_0000;
    Command::new("cmd").raw_arg(format!("/c {script}")).current_dir(std::env::temp_dir()).creation_flags(CREATE_NO_WINDOW).spawn()?;
    Ok(())
}
