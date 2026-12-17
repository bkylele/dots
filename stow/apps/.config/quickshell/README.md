# Quickshell IPC

Call the running shell with `qs ipc call <target> <function> [arguments...]`.
Use `qs ipc show` to list available calls and argument types.

```sh
qs ipc call panels toggle launcher
qs ipc call brightness set 60
qs ipc call notifications send "Build complete" "All checks passed"
qs ipc call wallpaper open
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

See [GEMINI.md](GEMINI.md) for configuration and development notes.
