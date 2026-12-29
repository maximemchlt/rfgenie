# rfgenie

Window animations for Windows 11, beside the [rustyfiles](https://github.com/gelenmedya/rustyfiles) dock: macOS' genie, which pours a
window into its icon in the dock, and all 32 effects of GNOME's [Burn-My-Windows](https://github.com/Schneegans/Burn-My-Windows) (fire,
matrix, broken glass, portal, T-Rex...). They play when a window is minimized or closed, and backwards when it returns or opens.

![The settings window](assets/settings.png)
![Some of the effects: closing on the left, opening on the right](assets/effects.png)

- **Settings:** open rfgenie. Each effect has its options and a preview; profiles use other effects for some apps, dialogs, on battery...
  The window follows rustyfiles' look. In English, French, Simplified Chinese and Korean; choose a language in settings or follow rustyfiles / Windows.
- **By itself, without rustyfiles' add-on page:** `rfgenie.exe --install` (a copy in `%LOCALAPPDATA%\rfgenie`, a start with Windows, a
  shortcut in the Start menu).
- **Remove:** `rfgenie.exe --uninstall` puts all of that back, and deletes the settings (`%APPDATA%\rfgenie`).

## What to know

- Needs Windows 11. The dock is expected at the bottom of the screen; without it the genie goes to the bottom middle.
- rustyfiles has its own animation for minimized windows ("Minimised windows fly toward the Dock", on at first). While it plays, rfgenie
  leaves minimizing and restoring to it, and says so in its settings; closing and opening keep their effects. It counts as playing when
  Windows' own window animations are on too, as it is made of them.
- The windows used last are pictured while they are in front, so that a closed one can still be shown. The pictures stay in the
  graphics card's memory; one of the screen, taken as a program makes a new window, is in memory for a second at most. Nothing is saved,
  and nothing is sent. rfgenie never uses the network (its menu opens links in the browser).
- No effect for: windows not used lately (the last four are kept), full-screen games and videos, windows protected from capture.
- While a window returns, the real one is hidden with a function of Windows that is not documented (`IApplicationView::SetCloak`, which
  tiling window managers use too). If a Windows update removes it, windows return without the effect.
- A new window is made see-through for a moment, before it first shows, so that it does not blink before its effect. A browser that
  starts cold still takes some 0.2 s until its effect begins. Most apps of the Microsoft Store open without one.
- With HyperGlass in rustyfiles, the settings window has Acrylic.

## Build

`cargo build --release`, tests: `cargo test`. The shaders are Burn-My-Windows' own (`bmw/shaders`), converted once by `tools/convert` to
`bmw/hlsl` and compiled into the program by `build.rs`. `tools/import.py` reads the effects' settings from a checkout of it.

## Licence

GPL-3.0-or-later, as Burn-My-Windows, by Simon Schneegans and its contributors, whose work the effects are.
See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
