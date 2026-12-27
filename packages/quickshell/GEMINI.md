# Quickshell: architecture and conventions

A Wayland shell for **niri**, written in QML on Quickshell 0.3.2 (no C++
plugins). The entry point is `shell.qml`. This file is the briefing for anyone,
human or agent, changing the code. `README.md` is the user guide:
configuration, IPC and keybinds.

## Design in one paragraph

There is no permanent bar. Each screen edge can reveal a **pill** when the
pointer hovers it (or a finger taps it), and clicking the pill unfolds it into a
**panel**: the pill's own background morphs into the panel's shape. Panels also
open from keybinds through IPC. Everything the user can arrange is an **ordered
list of string ids in `config/Config.qml`**, and each id maps to a file by
naming convention. Adding a widget, panel, tab, quick action or launcher
provider therefore means adding a file and writing its id in the config.

## API reference

`tools/qs-api.md` lists every type, property, method and signal of the
installed Quickshell 0.3.2, generated from its qmltypes. Check it before using
an API from memory.

## Design references

- Caelestia’s composition root starts the services that need to exist before
  a drawer is opened. Its per-screen drawer surfaces share a masked input
  region and keep their view logic outside the root. This shell uses that
  approach for the morphing edges and keeps IPC with each service.
  [Root](https://github.com/caelestia-dots/shell/blob/main/shell.qml) ·
  [Drawers](https://github.com/caelestia-dots/shell/blob/main/modules/drawers/ContentWindow.qml)
- Caelestia’s dashboard uses a grid for distinct groups, compact resource
  meters, and horizontal movement inside a clipped viewport. This dashboard
  applies those patterns around the original dot clock, calendar and quick
  actions. The calendar and dashboard share the same directional slide.
  [Dashboard grid](https://github.com/caelestia-dots/shell/blob/main/modules/dashboard/Dash.qml) ·
  [Resource meters](https://github.com/caelestia-dots/shell/blob/main/modules/dashboard/dash/Resources.qml) ·
  [Dashboard navigation](https://github.com/caelestia-dots/shell/blob/main/modules/dashboard/Content.qml)
- Noctalia’s Quickshell implementation stores remembered state separately,
  passes screen and identity to widgets at creation, and coordinates panels
  across outputs through one service. Here those roles belong to the typed
  QML defaults, `StateFile`, `Registry` and `Panels`.
  [State](https://github.com/noctalia-dev/noctalia/blob/legacy-v4/Commons/ShellState.qml) ·
  [Widget loader](https://github.com/noctalia-dev/noctalia/blob/legacy-v4/Modules/Bar/Extras/BarWidgetLoader.qml) ·
  [Panel service](https://github.com/noctalia-dev/noctalia/blob/legacy-v4/Services/UI/PanelService.qml)
- Noctalia v4 gives each session action a button and offers a single-row
  arrangement with confirmation. This session panel fits its icon controls and
  keeps action names available to keyboard and assistive technology.
  [Session menu source](https://github.com/noctalia-dev/noctalia/blob/f6c7c01bb3023e290a91fed130810f623fcdcc06/Modules/Panels/SessionMenu/SessionMenu.qml)
- Outfoxxed’s launcher keeps IPC and view lifetime together. Illogical
  Impulse’s shared styling bindings and Zephyr’s palette roles informed the
  central theme. The official examples show the native PipeWire tracking and
  shared PAM context used here.
  [Outfoxxed](https://git.outfoxxed.me/outfoxxed/nixnew/src/branch/master/modules/user/modules/quickshell/shell/launcher/Controller.qml) ·
  [Illogical Impulse](https://github.com/end-4/dots-hyprland) ·
  [Zephyr](https://github.com/flickowoa/zephyr/blob/main/quickshell/Colors.qml) ·
  [Official examples](https://github.com/quickshell-mirror/quickshell-examples)
- Caelestia, Noctalia and DankMaterialShell keep polling out of views: a
  service samples only while a consumer holds a reference, and keeps its last
  values in between. `Ref` and the `refs` counters follow Caelestia's and
  DMS's `Ref` (DMS adds the `active` gate); `SystemStats`, `Weather` and
  `Tailscale` follow Caelestia's per-domain services and Noctalia's
  registrant-gated `SystemStatService`.
  [Caelestia Ref](https://github.com/caelestia-dots/shell/blob/main/components/misc/Ref.qml) ·
  [DMS Ref](https://github.com/AvengeMedia/DankMaterialShell/blob/master/quickshell/Common/Ref.qml) ·
  [Caelestia VPN](https://github.com/caelestia-dots/shell/blob/main/services/VPN.qml) ·
  [Noctalia stats](https://github.com/noctalia-dev/noctalia/blob/legacy-v4/Services/System/SystemStatService.qml)
- Caelestia builds every button on one `ButtonBase` and its lists on
  `StyledListView`; `ButtonBase`, `TextButton` and `StyledListView` here do
  the same, so focus, keyboard activation and list defaults live in one
  place.
  [ButtonBase](https://github.com/caelestia-dots/shell/blob/main/components/controls/ButtonBase.qml) ·
  [StyledListView](https://github.com/caelestia-dots/shell/blob/main/components/containers/StyledListView.qml)

## Layout

```
shell.qml               entry: core services, Edges, and module loaders gated by Config.<module>.enabled
config/                 configuration (QML)
  Config.qml            THE USER'S FILE: overrides only. Never written by the shell.
  Defaults.qml          schema root: one typed property per section
  *Config.qml           one section each; every option has its default and a comment
theme/                  Theme.qml (tokens), Scheme.qml + schemes/*.qml (colours), Icons.qml
components/             styled primitives, Ref, and the extension contracts (Panel, PillWidget, EntryLoader, Registry, StateFile)
services/               singletons wrapping the system; each owns its IpcHandler
modules/<name>/         one feature each
  edges/                the per-screen overlay: EdgeSlot (strip + pill + morph), pills/*.qml
  dashboard/            DashboardPanel, DashboardTab (root of tabs/*.qml; hosts DetailOverlay), DetailPage (root of details/*.qml),
                        tabs/ (overview, player, resources), details/ (wifi, bluetooth, vpn, mixer), quickactions/, resources/
  <panel>/<Panel>Panel.qml   a panel (root type Panel)
  osk/                  on-screen keyboard: OskWindow.qml (window), OskKey.qml, layouts.js (pages, accents)
assets/                 icons.json (Nerd Font md-* glyph names), pam/
```

Import rules prevent cycles. `config` imports nothing from `qs`; `theme`
imports `config`; `components` imports `theme` and `config`; `services` imports
`config`, `components` (only `StateFile`/`Registry`) and other services;
`modules` may import anything.

## Configuration

The config is QML. `Defaults.qml` declares the sections
(`property LauncherConfig launcher: LauncherConfig {}`), and each
`*Config.qml` declares its options with defaults and doc comments. The user's
`Config.qml` is `pragma Singleton` plus `Defaults { ... }`, holding overrides
only:

```qml
Defaults {
    launcher.maxResults: 10                       // one option
    osd { timeout: 2000; volumeStep: 2 }          // several in a section
    edges.top.pill: ["clock", { id: "battery", showPercent: false }]   // lists replace
}
```

- Saving a watched configuration file reloads the shell. Quickshell scans
  imports from the root to discover shared QML modules. Built-in panels
  loaded by path can declare an explicit root import when other modules need
  their types. The lock turns off file watching while locked.
- Read config as `Config.<section>.<option>`. Never assign to `Config.*` at
  runtime.
- **To add an option**, add a property with a default and a comment to the
  section file. **To add a section**, add a file and a line in `Defaults.qml`.
- Don't put `on<Upper>` names on properties (`onPrimary`): QML parses those as
  signal handlers.
- **State the shell owns** (DND, idle inhibit, history, usage counts) goes in a
  `StateFile` (`$XDG_STATE_HOME/quickshell/<name>.json`), never in config.

## Ids → files (components/Registry.qml)

| kind | id `foo-bar` loads |
|---|---|
| pill widget | `modules/edges/pills/FooBar.qml` (root `PillWidget`) |
| panel | `modules/foo-bar/FooBarPanel.qml` (root `Panel`) |
| dashboard tab | `modules/dashboard/tabs/FooBar.qml` |
| quick action | `modules/dashboard/quickactions/FooBar.qml` |
| launcher provider | `modules/launcher/providers/FooBar.qml` (root `LauncherProvider`) |
| dashboard detail | `modules/dashboard/details/FooBar.qml` (root `DetailPage`), opened with `Dashboard.setDetail("foo-bar")` |

A config entry is an id string, or an object `{ id: "clock", format: "hh:mm" }`.
`EntryLoader` passes the object's other keys, plus context such as `screen`, as
**initial properties** through `setSource()`, so a widget declares each option
as a property with its default. An unknown id or bad option logs a warning and
renders nothing.

- **Pill widgets** set `available: false` when they have nothing to show (no
  battery, module disabled). The pill leaves them out, a cycling pill skips
  them, and an edge whose widgets are all unavailable has no pill. Never
  special-case a widget id in `EdgeSlot`.
- **Launcher providers** (`modules/launcher/LauncherProvider.qml`) declare
  `providerId`, override `search(query, limit)` and `activate(result)`, and
  emit `resultsChanged` when their results change on their own.
  `commandMode: true` makes a provider answer only queries starting with `>`.
  History lives in the `LauncherHistory` service.

## Edges and panels (modules/edges)

- `Edges` creates one transparent `WlrLayer.Overlay` per screen. The input
  mask covers the trigger strips, visible pills and their fixed hover
  corridors. While a panel is open or closing, the mask covers the screen.
  An open panel takes exclusive keyboard focus and clicking its scrim closes
  it.
- `EdgeSlot` separates pointer intent from the animated bounds. The pill can
  reverse mid-flight when the pointer re-enters. Panel geometry is available
  before opening and outgoing content stays loaded until the close completes,
  following Caelestia's drawer wrapper. [Drawer lifetime](https://github.com/caelestia-dots/shell/blob/main/modules/dashboard/Wrapper.qml)
- `services/Panels.qml` is the single source of truth: one open panel
  (`current`) on one screen (`screenName`). Hover, clicks, keybinds and IPC all
  go through `Panels.open/close/toggle`. The edge that lists a panel in
  `edges.<edge>.panels` hosts it.
- **Panel contract** (`components/Panel.qml`):
  - Size is `implicitWidth`/`implicitHeight`.
  - Declared properties: `placement` (`"edge"`|`"center"`), `verticalPosition`, `radius`, `background`, `dim`, and `acceptsOpeningInput` (collect keys typed during the morph and hand them to `receiveOpeningInput()`; the launcher uses it).
  - Hooks: `opened()` runs after the morph (focus text fields here). `closing()` runs when the close starts. `handleEscape()` returns true if the panel consumed Escape.
  - Close the panel with `Panels.close()`.
  - A panel whose config section of the same name has `enabled: false`
    (`notifications.enabled`) is not hosted; `Panels.edgeOf` checks it, so
    don't special-case panel ids.
- Edge morphs open on the emphasized curve (`Theme.anim.slow`) and close on
  the standard curve (`Theme.anim.exit`); panel content fades in during the
  morph and takes input once it ends. Dashboard slides use standard easing. The panel stays
  clipped to the moving bounds, and the shared page slide keeps both pages
  alive until the transition finishes.

## Theme (theme/Theme.qml)

- **Colours:** `Theme.color.<role>`. Roles are defined in `theme/Scheme.qml`;
  schemes live in `theme/schemes/<Name>.qml`, selected by `appearance.scheme`
  until the light/dark toggle (`services/ThemeMode.qml`, `theme` IPC, the
  `dark-mode` quick action) overrides it with `appearance.lightScheme` or
  `appearance.darkScheme`. Never write a hex literal in a module. Use
  `Theme.alpha(c, a)` for translucency and `Theme.mix(base, over, a)` for an
  opaque blend.
- **Layering:** a panel is `background` (the dashboard uses `surface`);
  grouped blocks inside it are `Card` (`card`, hairline border); chips and
  rows inside a card are `cardHigh`. Selected or highlighted items use
  `primaryContainer`/`primaryContainerText`; binary "on" states use
  `primary`/`primaryText`. Floating surfaces (popups, OSD, dialogs) are
  `surface` with a hairline border and an `Elevation`. Status colours are
  `success`, `warning` and `danger`.
- **Borders and shadows:** `Theme.border.{width,focus,color,strong}` (1px
  translucent hairlines, 2px accent focus rings; `appearance.borders`) and
  `Theme.elevation.{pill,popup,panel}` levels for `Elevation`
  (`appearance.shadows`). EdgeSlot draws the border and shadow of pills and
  panels, so panels don't draw their own.
- **Other tokens:** `Theme.font.{xs,sm,md,lg,xl,display}` and
  `Theme.font.{family,mono,icon}`; `Theme.radius.{xs,sm,md,lg,xl,full}`;
  `Theme.spacing.{xs,sm,md,lg,xl}`; `Theme.size.{pill,button,row,icon}`.
  Every interactive target is at least 40px so it works by touch.
- **Motion:** `Theme.anim.{fast,normal,slow,exit,emphasized}` durations
  (already 0 when animations are off) and Material 3 bezier curves in
  `Theme.anim.curves.{standard,standardDecel,standardAccel,emphasized,
  emphasizedDecel,emphasizedAccel,expressive,expressiveFast,effects}`.
  `Anim`/`ColorAnim` carry the defaults and take `curve:`. Enter with
  `emphasizedDecel`, leave quickly with `standardAccel`, move large surfaces
  on `emphasized`, and keep overshooting `expressive*` curves for small
  things (switch knobs, badges). Never write a literal duration.
- **Icons:** `Icon { name: "wifi" }`. Names are Nerd Font Material Design names
  without the `md-` prefix (`assets/icons.json`), never raw codepoints.

## Components (components/)

| Component | What it is |
|---|---|
| `StyledText` | Theme font and colour. **Plain text by default**, so set `textFormat` explicitly where rich text is wanted. |
| `Icon` | An icon from `assets/icons.json`, by name. |
| `StyledRect` | A rectangle that animates colour changes. |
| `Card` | A grouped block inside a panel: card tone, `radius.lg`, hairline border; `raised` steps it up to `cardHigh`. |
| `Elevation` | A soft drop shadow (`RectangularShadow`) that follows a sibling `target`: `Elevation { target: box; level: Theme.elevation.popup }`, declared before `box`. |
| `MeterBar`, `Sparkline` | Read-only levels: a bar that glides to `value` (0..1), and a scrolling history graph (`values` oldest first, `capacity` slots, `interval` between samples). |
| `VolumeRow` | Mute button, label, `Slider` and fixed-width percentage: the mixer's rows and the OSD. |
| `RoundedImage`, `AlbumArt` | An image clipped to rounded corners that fades in and crossfades on `source` changes (notification images, album art); `AlbumArt` adds the placeholder and a hairline. |
| `SectionHeader` | The small muted label over a group of controls. |
| `StateLayer` | The hover/press overlay and `clicked` for a rectangle. Mouse only: build buttons on `ButtonBase` instead. Bare `StateLayer` is right only for items the panel drives from the keyboard itself (launcher result rows via the search field, wallpaper tiles via the arrow keys). |
| `ButtonBase` | Base of every button: `StateLayer`, focus ring, Return/Enter/Space, `Accessible.Button`, optional secondary action (right-click, hold, Menu key). |
| `IconButton`, `TextButton` | Round icon button (`active` fills it) and text button, both on `ButtonBase`. |
| `Toggle` (on `ButtonBase`), `Slider`, `TextField`, `Divider` | Controls. Controls emit intent (`toggled`, `moved(v)`), and the owner writes the real state back, so they stay bound to the system state. `TextField { password: true }` (or `sensitive: true`) keeps input methods from learning the text. |
| `StyledListView` | `ListView` with the shell's defaults: clipped, no overscroll bounce, 2px row gap. |
| `Ref` | Holds a reference on a polling service while `active`: `Ref { service: Battery; active: root.visible }`. |
| `StyledWindow` | `PanelWindow` with namespace `quickshell-<name>` (niri layer-rules can match it), transparent. |
| `EntryLoader`, `Registry` | Resolve config ids to files. |
| `StateFile` | Persistent shell-owned state. |
| `Panel`, `PillWidget` | Root types of panels and pill widgets. A pill widget emits `revealRequested(ms)` to pop its pill out without hover (the workspaces pill on a switch). |
| `Debug` | `debug` IPC: `list`, `snapshot`, and `compile` (see Testing). |

## Services (services/)

- Services are singletons that wrap one system concern. Each **owns its
  `IpcHandler`**, in the same file. Singletons are created lazily, so anything
  owning IPC or needing to run from startup must be referenced eagerly. Core
  services are in `shell.qml` `eagerServices`; a module's entry file
  references its own.
- Prefer native Quickshell modules (Pipewire, Mpris, Networking, Bluetooth,
  Notifications, Pam, Polkit, IdleMonitor). Use event streams
  (`Process`/`Socket` + `SplitParser`) next. Poll last, and only while needed:
  the service polls while `refs > 0`, and views hold a `Ref` (see
  `SystemStats.qml`, `Weather.qml`, `Tailscale.qml`, `Wifi.qml`). Views never
  poll or run processes themselves, and services keep their last values so a
  reopened panel has data at once.
- Guard system changes made without a command (a D-Bus property, a device
  method) with `if (!Exec.allowed("toggle Wi-Fi")) return;`; commands go
  through `Exec.system()`, which checks the dry run itself.
- Read files with `FileView`, not `cat` in a `Process`.
- Pass `Process.command` as an argv array. Never interpolate user strings into
  `sh -c`; if a shell is unavoidable, pass the values as `"$1"` arguments.
- Detached programs:
  `["setsid", "-f", "sh", "-c", "exec \"$@\" </dev/null >/dev/null 2>&1", "sh", ...argv]`.
  Closing stdio matters: Electron apps (Vesktop) die with EPIPE when they
  inherit Quickshell's pipes.
- `Niri.qml`:
  - The event stream mirrors workspaces, windows, focused output, overview
    state and keyboard layouts.
  - `Niri.action("PowerOffMonitors")` sends actions.
  - `Niri.focusedOutput` / `Niri.focusedScreen` give the screen the user is
    on.
  - Every reconnect attempt uses a fresh `Socket`, because Quickshell's
    `Socket` can't redial.
- Cross-module interfaces are owned by one module each:
  - `Notifs`: `dnd`, `toggleDnd()`, `send()`; owned by notifications.
  - `Idle`: `inhibited`, `toggleInhibit()`; owned by idle.
  - `ThemeMode`: `dark`, `setDark()`, `toggle()`, `reset()`; writes `Theme.schemeOverride`, the only writer of it.
  - `Lock`: `locked`, `lock()`; owned by lock.
  - `Session`: `lock/suspend/logout/reboot/poweroff`; owned by session.
  - `Osk`: `visible`, `show(screen)`, `hide()`, `toggle()`; owned by osk. The edge overlay calls `show` on a touch swipe up from the bottom edge (`oskSwipe` in `modules/edges/Overlay.qml`).
- Dashboard services, one per domain: `Wifi` (networks, connect flow, the
  scanner), `Tailscale`, `Power` (power profiles), `BluetoothControl`,
  `SystemStats`, `Weather`, `Media`, `Audio`. `Dashboard` holds navigation
  only: the shown `tab` and the open `detail` page (and the `dashboard` IPC).
  - `Media`: the active player is the user's `select()` choice while it
    exists, else a playing one, else the first. `MprisPlayer.position` only
    updates when `positionChanged()` is emitted, so Media emits it every
    500 ms while `refs > 0` and something plays.
  - `Audio`: the default sink (volume, OSD, `audio` IPC) plus `sinks`,
    `sources`, `streams` (playback streams), `setDefaultSink/Source`,
    `setNodeVolume/Muted` and the microphone. Every node is tracked by one
    `PwObjectTracker`, since untracked nodes have no bound audio properties.
  - `SystemStats`: `refs` sample CPU, memory, temperature and uptime;
    `detailRefs` (`Ref { counter: "detailRefs" }`) add histories, per-core
    load, network, disks (`df`, every 5th tick) and processes (`top`, whose
    second frame is current load, unlike `ps`'s lifetime average).
  - `Sun`: today's sunrise/sunset from a local NOAA calculation; the location
    is configured or looked up from the IP (cached a week). `ThemeMode`
    applies it once per sun phase, so a manual toggle lasts until the next
    sunrise or sunset, and writes the mode to dconf when
    `appearance.syncDesktop` is on.
- An OSD never shows over an open panel (the dashboard shows the same
  levels).
- Names that Quickshell already uses (`Bluetooth`, `PowerProfiles`,
  `Networking`, ...) must not be reused for services: grep `tools/qs-api.md`.

## IPC

`qs ipc call <target> <function> [args]`; `qs ipc show` lists everything.
- Targets are named after the domain (`panels`, `audio`, `brightness`,
  `media`, `lock`, `idle`, `notifications`, `launcher`).
- Functions take typed parameters (prefer `string`) and return a `string` when
  they report something.
- Provide `toggle` and also idempotent `open`/`close`/`enable`/`disable`.
- niri keybinds call these:
  `Mod+P { spawn "qs" "ipc" "call" "panels" "toggle" "launcher"; }`.

## Hard-won rules (keep these)

**Wi-Fi**
- Passphrases go through `WifiNetwork.connectWithPsk()`. Never shell out to
  `nmcli … password …`, because the passphrase ends up in `/proc/*/cmdline`.
  Call `connect()` first, and ask for a password only after
  `connectionFailed(NoSecrets)`.
- Only `WpaPsk`, `Wpa2Psk` and `Sae` networks can take a PSK.

**Enums**
- Compare enums symbolically. On this build:
  - `BluetoothDeviceState` is `Disconnected=0`, `Connected=1`, `Disconnecting=2`, `Connecting=3`.
  - `WifiSecurityType` is `Sae=1`, `Wpa2Eap=2`, `Wpa2Psk=3`, `WpaEap=4`, `WpaPsk=5`, `Owe=9`, `Open=10`.

**Lists and models**
- Lists whose items update constantly (Wi-Fi signal strength) are recomputed
  imperatively, on a timer or on membership change, and never in a binding;
  otherwise rows reorder and jitter.
- Keep `Repeater` models stable. Rebuilding the array destroys delegates and
  kills their animations. Put live state in bindings inside the delegate.

**State**
- A shared writable device property (`WifiDevice.scannerEnabled`) must have one
  writer, a singleton, not one per screen.

**Notifications**
- A dismissed popup stays in `Notifs.entries` until its slide-out finishes
  (`Notice.deferCleanup()`), so the delegate keeps its contents while it
  animates. `NoticeList` holds the shared slide transitions.
- History groups by `appName`: one flat `ScriptModel` where a string is a
  group header and a Notice a row. A new popup replaces a visible popup from
  the same app (`Notice.stacked` counts them, shown as "+N").
- Never render notification markup directly: `Notifs.parseBody` keeps only
  b/i/u/br and the first local `<img>`, and only when
  `notifications.bodyMarkup` is on. Remote images are never fetched.

**Lock screen**
- `WlSessionLockSurface.color` must be opaque: niri shows red through
  transparent pixels.
- Set `Quickshell.watchFiles` to false while locked: a reload while locked
  strands the session.
- Handle PAM prompts in `onPamMessage` with `responseRequired`.
- Set `locked = false` before quitting.

**Lifecycle and loading**
- Keep long-lived windows alive and hide them, rather than destroying and
  recreating surfaces.
- `LazyLoader`/`Loader` content that has an exit animation stays loaded until
  the animation ends.
- `qs.*` modules are registered only for directories that a statically
  loaded file imports. A directory used only by on-demand files (tabs,
  details) must be imported in `shell.qml` (as `modules/dashboard/resources`
  is), or `import qs.modules...` fails with "module is not installed".

**On-screen keyboard**
- The OSK surface keeps `WlrKeyboardFocus.None`, so the focused window still receives the keys wtype types. Never give it focus.
- Keys are injected with `wtype -k <keysym>` through one queued `Process` in `services/Osk.qml`, so fast taps keep their order. Characters go as keysyms (`U<hex>` for non-alphanumerics), so the result doesn't depend on the xkb layout.
- Keys use a `TapHandler` each, not `MouseArea`/`StateLayer`, so several fingers can type at once.
- Modifier keys (Shift, Ctrl, Alt, Super) report press/release to `Osk.holdMod()`: held, they apply to every key typed meanwhile and their release does nothing; with no key typed in between, the release is a tap and latches as before. Capitals go to wtype as `U<hex>` too, because `wtype -k` matches keysym names case-insensitively (`-k H` types `h`).
- It must never open on its own (no tablet-mode or text-field detection): only the swipe or IPC.
- The swipe zone is two pieces, either side of the bottom slot's strip and pill (plus `swipeGapMargin`), so the bottom pill's own swipe never opens the keyboard.
- Dragging the space bar moves the cursor: once the finger travels one `cursorStepX`/`cursorStepY` from where it went down, the key turns into a trackpad and the release types nothing. A tap types a space. Its TapHandler uses `ReleaseWithinBounds` so it keeps the finger off the key, and `Osk.moveCursor` sends plain arrows without using up the Ctrl/Alt/Super latches.
- Keys with a latched Ctrl/Alt/Super go through a persistent `dotool` (uinput) instead of wtype: niri sends virtual-keyboard (wtype) input straight to the focused client and never matches it against its binds. dotool runs while the OSK is visible; if it exits (no /dev/uinput access), combos fall back to wtype until the next `show()`.

## Testing

The live config at `~/dots/stow/apps/.config/quickshell` hot-reloads the
running desktop. Work in the staging tree. A virtual KWin session can host a
niri compositor for tests, and a nested niri window is available for
interactive checks.

```sh
tools/qstest.sh --virtual 1 "panels open launcher" "debug snapshot overlay /tmp/launcher.png"
tools/nested.sh start
tools/qstest.sh 1 "panels open launcher"
```

- `qstest.sh` runs IPC by PID and prints the startup and runtime log. Both
  modes use a private session D-Bus and temporary state directory. The
  virtual mode also uses a private PipeWire server when available.
- `QS_DRY_RUN=1` blocks system power, volume, brightness, and media writes.
  Polkit and the sleep inhibitor are disabled. The lock and DPMS can run
  inside the test compositor.
- `debug snapshot <window-name> <png>` renders window contents in either
  compositor. Flatten a transparent snapshot with
  `magick x.png -background "#777" -flatten small.png`.
- `debug compile <paths>` compiles files (comma- or space-separated, relative
  to the shell) without creating them. Tabs, details, quick actions and
  providers only load on demand, so compile them after changing them:
  `tools/qstest.sh --virtual 0 "debug compile $(grep -rL 'pragma Singleton' --include=*.qml modules components | paste -sd,)"`.
- `QS_TEST_KWIN` points `--virtual` at a `kwin_wayland` binary that isn't on
  `PATH`.
