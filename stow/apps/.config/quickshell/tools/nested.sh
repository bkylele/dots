#!/usr/bin/env bash
# Nested niri compositor for testing the shell without touching the real session.
#   tools/nested.sh start   start it (if not running) and move its window off-screen to the last workspace
#   tools/nested.sh env     print WAYLAND_DISPLAY / NIRI_SOCKET exports for it
#   tools/nested.sh stop
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
run=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
pidfile=$run/qs-nested-niri.pid

running() { [[ -f $pidfile ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null; }
socket() { ls "$run"/niri.*."$(cat "$pidfile")".sock 2>/dev/null | head -1; }

case ${1:-} in
start)
    if running; then echo "already running"; exit 0; fi
    WAYLAND_DISPLAY=${QS_PARENT_WAYLAND_DISPLAY:-$WAYLAND_DISPLAY} setsid -f sh -c 'echo $$ > "$1"; exec niri -c "$2" >/dev/null 2>&1' sh "$pidfile" "$here/nested-niri.kdl"
    for _ in $(seq 50); do [[ -n $(socket) ]] && break; sleep 0.1; done
    # Park the nested window on the last (empty) workspace of the parent niri.
    win=$(niri msg -j windows | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{const w=JSON.parse(s).filter(w=>w.app_id==="niri").pop(); console.log(w?w.id:"")})')
    last=$(niri msg -j workspaces | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{const ws=JSON.parse(s); const f=ws.find(w=>w.is_focused); console.log(Math.max(...ws.filter(w=>w.output===f.output).map(w=>w.idx)))})')
    [[ -n $win ]] && niri msg action move-window-to-workspace --window-id "$win" --focus false "$last"
    echo "started: $(socket)"
    ;;
env)
    running || { echo "nested niri not running: tools/nested.sh start" >&2; exit 1; }
    s=$(socket); d=${s#"$run"/niri.}; d=${d%%.*}
    echo "export WAYLAND_DISPLAY=$d NIRI_SOCKET=$s QS_TEST_NESTED=1"
    ;;
stop)
    running && kill "$(cat "$pidfile")" && rm -f "$pidfile" && echo stopped || echo "not running"
    ;;
*)
    echo "usage: $0 start|env|stop" >&2; exit 2
    ;;
esac
