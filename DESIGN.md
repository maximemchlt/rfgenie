# How rfgenie is made

A closed window can no longer be pictured, so the window in front is captured while it is open (`src/gpu.rs`). When Windows says that
one was minimized, hidden or destroyed (`src/main.rs`), its last picture is played on a see-through overlay.

| File | What |
|---|---|
| `src/main.rs` | the events, the loop, the guard that starts the program anew when Windows' capture service hangs |
| `src/gpu.rs` | capture (Windows.Graphics.Capture) and drawing (Direct3D 11, DirectComposition) |
| `src/effects.rs`, `bmw/` | the effects of Burn-My-Windows: what goes into their shaders |
| `src/genie.rs` | the genie's shape |
| `src/dock.rs` | where a window's icon is: rustyfiles does not tell, so the bar is measured and the icons counted |
| `src/cloak.rs` | keeps the real window out of sight while its picture returns |
| `src/veil.rs` | keeps a new window unseen from before it is shown until the shell can hide it, and pictures what is behind it |
| `src/config.rs` | settings, profiles, languages |
| `src/ui.rs`, `src/preview.rs` | the settings window and the previews: processes of their own, so they cost nothing when closed |
| `src/setup.rs` | `--install`, `--uninstall`, the start with Windows |

Beside rustyfiles, not in it: a changed dock would have to be made again at each of its updates.
