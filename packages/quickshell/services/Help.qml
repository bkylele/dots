pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// A printable reference for the shell's IPC targets and functions.
Singleton {
    id: root

    readonly property string manual: `QUICKSHELL IPC MANUAL

Usage: qs ipc call <target> <function> [arguments...]
Print this manual: qs ipc call help manual
List live targets and argument types: qs ipc show

panels
  open <id>             Open a panel
  toggle <id>           Toggle a panel
  close                 Close the open panel
  current               Print the open panel id
  list                  Print panel ids available on configured edges
  peek <edge>           Reveal an edge pill (top, bottom, left, right)

audio
  up                    Raise audio volume
  down                  Lower audio volume
  mute                  Mute audio
  unmute                Unmute audio
  toggleMute            Toggle audio mute
  micMute               Mute the microphone
  micUnmute             Unmute the microphone
  toggleMicMute         Toggle microphone mute
  sinks                 Print output devices (* marks the default)
  setSink <name>        Make an output device the default

brightness
  up                    Raise screen brightness
  down                  Lower screen brightness
  set <percent>         Set brightness to a percentage

media
  toggle                Toggle play/pause
  stop                  Stop playback
  next                  Play the next track
  previous              Play the previous track
  seek <seconds>        Jump to a position in the track
  shuffle               Toggle shuffle
  loop                  Cycle repeat: off, playlist, track
  player                Switch to the next media player

notifications
  dnd                   Print do-not-disturb state
  setDnd <true|false>   Set do-not-disturb state
  toggleDnd             Toggle do-not-disturb
  send <summary> <body> Show a shell notification
  clear                 Clear notification history
  sendUrgent <summary> <body> <low|normal|critical>
                        Show a shell notification with an urgency
  dismissAll            Dismiss every notification popup on screen

idle
  inhibited             Print idle-inhibit state
  setInhibited <bool>   Enable or disable idle inhibition
  toggleInhibit         Toggle idle inhibition

lock
  lock                  Lock the session
  status                Print lock state

session
  lock                  Lock the session
  suspend               Suspend the session
  logout                Log out
  reboot                Reboot
  poweroff              Power off

wallpaper
  open                  Open the wallpaper selector
  toggle                Toggle the wallpaper selector
  next                  Select the next wallpaper
  previous              Select the previous wallpaper

osk
  open                  Show the on-screen keyboard
  close                 Hide the on-screen keyboard
  toggle                Toggle the on-screen keyboard
  status                Print whether it is open and where

theme
  get                   Print the active colour scheme
  dark                  Switch to the dark scheme
  light                 Switch to the light scheme
  toggle                Switch between light and dark
  reset                 Forget the toggle (follow the sun or appearance.scheme)
  sun                   Print today's sunrise and sunset

dashboard
  tab <id>              Open the dashboard on a tab (overview, player, resources)
  detail <id>           Open a detail page (wifi, bluetooth, vpn, mixer)
  tabs                  Print the dashboard's tab ids

debug
  list                  Print registered window keys
  snapshot <key> <path> Save a window snapshot as a PNG
  compile <paths>       Compile QML files (comma-separated) and print errors

Notifications, idle, and lock calls may be disabled by their config sections.
Wallpaper selection cycles through images in quickshell/wallpapers. Tab cycles
Crop, Fit, and Stretch image modes while the selector is open.`

    IpcHandler {
        target: "help"

        function manual(): string {
            return root.manual;
        }
    }
}
