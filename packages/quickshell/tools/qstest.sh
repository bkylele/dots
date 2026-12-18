#!/usr/bin/env bash
# Run the staged shell and send IPC only to the instance started here.
# Usage: qstest.sh [--virtual|--live] [seconds] ["target function args" ...]
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
config=$(dirname "$here")
mode=nested
case ${1:-} in
    --nested) mode=nested; shift ;;
    --virtual) mode=virtual; shift ;;
    --live) mode=live; shift ;;
esac
seconds=${1:-1}
if (( $# )); then shift; fi

if [[ ${QS_TEST_PRIVATE_BUS:-0} != 1 ]]; then
    exec dbus-run-session -- env QS_TEST_PRIVATE_BUS=1 "$0" "--$mode" "$seconds" "$@"
fi

test_dir=$(mktemp -d "${TMPDIR:-/tmp}/quickshell-test.XXXXXX")
log=$test_dir/quickshell.log
pids=()

cleanup() {
    for pid in "${pids[@]}"; do
        kill "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
    done
    if [[ -f $log ]]; then cat "$log"; fi
    echo "(logs and temporary state: $test_dir)"
}
trap cleanup EXIT

export QS_DRY_RUN=1
export XDG_STATE_HOME=$test_dir/state
export XDG_CACHE_HOME=$test_dir/cache
export XDG_DATA_HOME=$test_dir/data

wait_for_socket() {
    local socket_path=$1
    for ((attempt = 0; attempt < 60; attempt++)); do
        [[ -S $socket_path ]] && return 0
        sleep 0.1
    done
    echo "Timed out waiting for $socket_path" >&2
    return 1
}

if [[ $mode == virtual ]]; then
    export XDG_RUNTIME_DIR=$test_dir/runtime
    export XDG_CONFIG_HOME=$test_dir/config
    mkdir -m 700 "$XDG_RUNTIME_DIR"
    unset DISPLAY WAYLAND_DISPLAY NIRI_SOCKET PIPEWIRE_RUNTIME_DIR PIPEWIRE_REMOTE
    kwin=${QS_TEST_KWIN:-kwin_wayland}
    "$kwin" --virtual --no-lockscreen --no-global-shortcuts --no-kactivities \
        --width 1600 --height 1080 --socket qs-test-parent >"$test_dir/kwin.log" 2>&1 &
    pids=("$!")
    wait_for_socket "$XDG_RUNTIME_DIR/qs-test-parent"

    WAYLAND_DISPLAY=qs-test-parent niri -c "$here/nested-niri.kdl" >"$test_dir/niri.log" 2>&1 &
    niri_pid=$!
    pids=("$niri_pid" "${pids[@]}")
    for ((attempt = 0; attempt < 60; attempt++)); do
        sockets=("$XDG_RUNTIME_DIR"/niri.*."$niri_pid".sock)
        [[ -S ${sockets[0]} ]] && break
        sleep 0.1
    done
    wait_for_socket "${sockets[0]}"
    export NIRI_SOCKET=${sockets[0]}
    display=${NIRI_SOCKET##*/niri.}
    export WAYLAND_DISPLAY=${display%%.*}
    export QS_TEST_NESTED=1

    if command -v pipewire >/dev/null; then
        pipewire >"$test_dir/pipewire.log" 2>&1 &
        pids=("$!" "${pids[@]}")
        wait_for_socket "$XDG_RUNTIME_DIR/pipewire-0"
    fi
elif [[ $mode == nested ]]; then
    nested_env=$("$here/nested.sh" env)
    eval "$nested_env"
else
    export QS_TEST_NESTED=0
fi

QT_NO_XDG_DESKTOP_PORTAL=1 qs --no-color -p "$config" >"$log" 2>&1 &
shell_pid=$!
pids=("$shell_pid" "${pids[@]}")
for ((attempt = 0; attempt < 60; attempt++)); do
    grep -q "Configuration Loaded" "$log" && break
    kill -0 "$shell_pid" 2>/dev/null || break
    sleep 0.1
done
grep -q "Configuration Loaded" "$log"

for call in "$@"; do
    read -r -a arguments <<< "$call"
    echo ">>> $call"
    qs ipc --pid "$shell_pid" call "${arguments[@]}"
    sleep 0.65
done
sleep "$seconds"
kill -0 "$shell_pid"
