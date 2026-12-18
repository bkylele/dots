#!/usr/bin/env bash
# Capture the current WAYLAND_DISPLAY's first screen to a PNG with a throwaway
# Quickshell instance (ScreencopyView). Doesn't touch the clipboard.
# Only works where the compositor is rendering (the real screen, or a visible
# nested window); for a hidden nested compositor use `debug snapshot`.
#   tools/shot.sh out.png
here=$(cd "$(dirname "$0")" && pwd)
SHOT_OUT=$(realpath -m "$1") qs -p "$here/shot.qml" 2>&1 | sed 's/\x1b\[[0-9;]*m//g' | grep -E 'SAVED|TIMEOUT|ERROR'
