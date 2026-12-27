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
| `audio` | `up`, `down`, `mute`, `unmute`, `toggleMute`, `micMute`, `micUnmute`, `toggleMicMute`, `sinks`, `setSink <name>` |
| `brightness` | `up`, `down`, `set <percent>` |
| `media` | `toggle` (play/pause), `stop`, `next`, `previous`, `seek <seconds>`, `shuffle`, `loop`, `player` (next player) |
| `notifications` | `dnd`, `setDnd <true/false>`, `toggleDnd`, `send <summary> <body>`, `sendUrgent <summary> <body> <low/normal/critical>`, `dismissAll` (popups on screen), `clear` (history) |
| `idle` | `inhibited`, `setInhibited <true/false>`, `toggleInhibit` (caffeine) |
| `lock` | `lock`, `status` |
| `session` | `lock`, `suspend`, `logout`, `reboot`, `poweroff` |
| `wallpaper` | `open`, `toggle`, `next`, `previous` |
| `theme` | `get`, `dark`, `light`, `toggle`, `reset` (follow the sun or `appearance.scheme` again), `sun` (today's sunrise and sunset) |
| `dashboard` | `tab <id>` (open on `overview`, `player` or `resources`), `detail <id>` (`wifi`, `bluetooth`, `vpn`, `mixer`), `tabs` |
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
bottom row. Tap one to latch it for the next key, or hold it while typing
other keys, as on a real keyboard. Combos are sent with `dotool`
through `/dev/uinput`, so niri's keybinds see them. That needs
`hardware.uinput.enable` and the `uinput` group; without it, combos still
reach apps but not niri. Tap the space bar for a space, or drag along it to
move the cursor. Swiping up from the middle of the bottom edge, where the
bottom pill sits, opens that pill's panel instead of the keyboard. Options
live in `config/OskConfig.qml`, set through an `osk { ... }` block in
`Config.qml`.

See [GEMINI.md](GEMINI.md) for configuration and development notes.

## Light and dark mode

Two schemes ship in `theme/schemes/`: `light` and `dark`. By default the
shell follows the sun: light from sunrise, dark from sunset. The times are
calculated locally from your location, which is looked up from your IP
address about once a week unless you set `appearance.latitude` and
`appearance.longitude`. `qs ipc call theme sun` prints today's times.

Flip modes by hand with the moon/sun quick action or
`qs ipc call theme toggle`; that choice holds until the next sunrise or
sunset. `appearance.followSun: false` turns the schedule off, and then
`appearance.scheme` picks the starting scheme. The toggle switches between
`appearance.lightScheme` and `appearance.darkScheme`, so a custom scheme can
take either slot.

The mode also goes to the rest of the desktop (`appearance.syncDesktop`): the
shell writes `org.gnome.desktop.interface` `color-scheme` (which
xdg-desktop-portal hands to GTK 4/libadwaita, Qt 6, Firefox and Electron
apps) and `gtk-theme` (`adw-gtk3` / `adw-gtk3-dark` for GTK 3 apps) through
dconf. NixOS needs `programs.dconf.enable` and the `adw-gtk3` package.
`appearance.borders` and `appearance.shadows` turn the hairline borders and
drop shadows off.

## Dashboard

The dashboard has three tabs; the chevrons, or `qs ipc call dashboard tab
<id>`, move between them.

- **Overview:** the clock, the weather, quick actions and the calendar.
- **Player:** the active MPRIS player with album art, a seek bar, transport,
  shuffle and repeat, a player switcher when several are running, and the
  player's own volume. The mixer button opens the **volume mixer**: output
  and input devices (click one to make it the default), master and
  microphone levels, and a level for every app playing sound.
- **Resources:** CPU (with history and per-core load), memory and swap,
  network throughput, the busiest processes, disks, battery health and
  uptime. Sampling runs only while the tab is open.

## Workspaces

The left edge shows niri's workspaces on that screen: a hollow dot for each,
filled for the active one. It pops out for a moment whenever you switch
workspace (`{ id: "workspaces", revealDuration: 1200 }` sets how long) and
on hover, like every edge pill.

## Notifications

Popups from the same app replace each other and show a "+N" count. The
history panel groups notifications by app; click a group's header to expand
it. Replies can be typed into apps that support inline reply, and images
sent with a notification are shown. `notifications.bodyMarkup` allows bold,
italic, underline and local images in notification text.
`qs ipc call notifications dismissAll` hides every popup on screen; `clear`
empties the history.

## Further work

Ideas for a more complete desktop, not built yet:

- **System tray** (`Quickshell.Services.SystemTray`) for apps like Discord,
  Steam, Syncthing and nm-applet, in a pill or on a dashboard tab.
- **Clipboard history**: a launcher provider over `cliphist` (e.g. a `:`
  prefix).
- **Screenshots and screen recording**: region, window and screen captures
  through niri's screenshot actions, with a preview notification (copy, edit,
  open) and a recording indicator.
- **Brightness slider and Night Light** on the dashboard (`wlsunset` or
  `gammastep`), sharing `Sun` with the light/dark schedule.
- **Privacy indicators** for the microphone, camera and screen sharing, and a
  microphone-mute key shown in the OSD.
- **Keyboard layout indicator** and switcher: `Niri` already tracks
  `keyboardLayouts`.
- **Settings panel** for the options changed most (scheme, dashboard size,
  animation speed, pill placement) without editing QML.
- **Notifications**: do-not-disturb on a schedule or while a fullscreen app
  is focused.
- **Removable drives**: a notification on plug-in with mount, open and eject
  actions (UDisks2).
- **More launcher providers**: emoji and symbols, unit and currency
  conversion, web search, files.
- **Lock screen extras**: media controls and a notification count.
- **App theming beyond the color scheme**: generate qt6ct / Kvantum and GTK
  CSS colours from the shell's scheme, so Qt 5/6 and GTK 3 apps match its
  palette, not just its light/dark mode.
- **Display profiles**: switch output layouts on dock/undock (kanshi or
  niri config), with an OSD.
- **Workspace overview**: window titles/icons per workspace in the
  workspaces pill on hover.
