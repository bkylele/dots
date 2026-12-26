# Quickshell IPC

Call the running shell with `qs ipc call <target> <function> [arguments...]`.
Use `qs ipc show` to list available calls and argument types.

```sh
qs ipc call panels toggle launcher
qs ipc call brightness set 60
qs ipc call notifications send "Build complete" "All checks passed"
qs ipc call wallpaper open
qs ipc call theme toggle
qs ipc call help manual
```

| Target | Functions |
| --- | --- |
| `panels` | `open <id>`, `toggle <id>`, `close`, `current`, `list`, `peek <edge>` |
| `audio` | `up`, `down`, `mute`, `unmute`, `toggleMute` |
| `brightness` | `up`, `down`, `set <percent>` |
| `media` | `toggle` (play/pause), `stop`, `next`, `previous` |
| `notifications` | `dnd`, `setDnd <true/false>`, `toggleDnd`, `send <summary> <body>`, `clear` |
| `idle` | `inhibited`, `setInhibited <true/false>`, `toggleInhibit` (caffeine) |
| `lock` | `lock`, `status` |
| `session` | `lock`, `suspend`, `logout`, `reboot`, `poweroff` |
| `wallpaper` | `open`, `toggle`, `next`, `previous` |
| `theme` | `get`, `dark`, `light`, `toggle`, `reset` (follow `appearance.scheme` again) |
| `osk` | `open`, `close`, `toggle`, `status` |
| `debug` | `list`, `snapshot <window> <png-path>`, `compile <qml-paths>` |
| `help` | `manual` (prints the IPC manual) |

Print the full manual at any time with `qs ipc call help manual`.

Default panels are `dashboard`, `launcher`, `session`, `notifications`, and
`wallpaper`.
Use `panels list` to see your configured panel IDs. `panels peek` accepts
`top`, `bottom`, `left`, or `right`.

Wallpaper images live in `wallpapers/`. Open the cyclic picker with
`qs ipc call wallpaper open`; the left and right arrows or keyboard arrows
switch images, Tab cycles Crop, Fit, and Stretch modes, and Escape closes the
picker.

The on-screen keyboard opens by swiping up from the bottom edge of a
touchscreen, or with `qs ipc call osk toggle`. It never opens on its own. The
key in its bottom-right corner hides it. Keys are typed with `wtype`, which
`default.nix` puts on the wrapper's PATH. Long-press a key with a dot for
accents, and double-tap Shift for caps lock. Ctrl, Super and Alt sit on the
bottom row and latch for the next key. Hold the space bar and drag to move the
cursor. Swiping up from the middle of the bottom edge, where the bottom pill
sits, opens that pill's panel instead of the keyboard. Options live in
`config/OskConfig.qml`, set through an `osk { ... }` block in `Config.qml`.

See [GEMINI.md](GEMINI.md) for configuration and development notes.

## Light and dark mode

Two schemes ship in `theme/schemes/`: `light` and `dark`. `appearance.scheme`
in `Config.qml` picks the starting one. Flip between them with the moon/sun
quick action on the dashboard or `qs ipc call theme toggle`; the choice is
remembered across restarts until `qs ipc call theme reset`. The toggle
switches between `appearance.lightScheme` and `appearance.darkScheme`, so a
custom scheme can take either slot. `appearance.borders` and
`appearance.shadows` turn the hairline borders and drop shadows off.
