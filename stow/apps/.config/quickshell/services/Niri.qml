pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// niri IPC over $NIRI_SOCKET.
//
// One long-lived socket subscribes to the event stream and keeps a mirror of the
// compositor's state; requests (actions) each use a short-lived socket of their
// own, because once a connection has sent "EventStream" it only streams events.
//
// Protocol reference: https://yalter.github.io/niri/niri_ipc/
//
// Usage:
//   Niri.focusedOutput                       // "eDP-1"
//   Niri.focusedScreen                       // the matching ShellScreen
//   Niri.action("PowerOffMonitors")
//   Niri.action("FocusWorkspace", { reference: { Index: 2 } })
Singleton {
    id: root

    readonly property string socketPath: Quickshell.env("NIRI_SOCKET") ?? ""
    readonly property bool available: socketPath !== ""

    // --- Mirrored state (replaced wholesale on change, so bindings update) ---
    property var workspaces: []           // sorted by output, then idx
    property var windows: ({})            // id -> window object
    property var focusedWindowId: null
    property bool overviewOpen: false
    property var keyboardLayouts: []
    property int keyboardLayoutIndex: 0

    readonly property var focusedWorkspace: workspaces.find(w => w.is_focused) ?? null
    readonly property var focusedWindow: focusedWindowId !== null ? (windows[focusedWindowId] ?? null) : null

    // The output the user is interacting with. With niri this is the output of the
    // focused workspace (follows the pointer if `focus-follows-mouse` is on).
    readonly property string focusedOutput: focusedWorkspace?.output ?? ""

    readonly property ShellScreen focusedScreen: {
        const screens = Quickshell.screens;
        return screens.find(s => s.name === focusedOutput) ?? screens[0] ?? null;
    }

    function workspacesOn(output: string): var {
        return workspaces.filter(w => w.output === output);
    }

    // Sends a niri `Action`. `args` is the action's payload object (omit for unit
    // actions). `callback`, if given, receives the parsed reply.
    function action(name: string, args: var, callback: var): void {
        const payload = {};
        payload[name] = args ?? {};
        request({ Action: payload }, callback);
    }

    // Sends any request, e.g. request("FocusedOutput", r => ...).
    function request(body: var, callback: var): void {
        if (!available)
            return;
        requestSocket.createObject(root, {
            body: JSON.stringify(body),
            callback: callback ?? null
        });
    }

    // niri takes ~2s to send the first event-stream message, but answers plain
    // requests in milliseconds. Seed the mirror with requests so the focused output
    // is known at startup; the stream's own full snapshot supersedes it.
    property bool streamSynced: false

    function seed(): void {
        request("Workspaces", r => {
            if (!streamSynced && r?.Ok?.Workspaces)
                handleEvent({ WorkspacesChanged: { workspaces: r.Ok.Workspaces } });
        });
        request("Windows", r => {
            if (!streamSynced && r?.Ok?.Windows)
                handleEvent({ WindowsChanged: { windows: r.Ok.Windows } });
        });
    }

    // --- Event stream ---
    // Quickshell's Socket cannot redial once a connection attempt has failed
    // (setting `connected` again is a no-op), so every attempt gets a fresh
    // Socket from this Loader. Retries back off from 0.5s to 10s.
    readonly property bool connected: streamLoader.item?.connected ?? false
    property int retryDelay: 500

    Loader {
        id: streamLoader

        active: root.available
        // Dial only once `item` exists: a unix connect can complete synchronously.
        onLoaded: item.connected = true

        sourceComponent: Socket {
            path: root.socketPath

            onConnectedChanged: {
                if (connected) {
                    root.retryDelay = 500;
                    write('"EventStream"\n');
                    flush();
                    root.seed();
                } else {
                    root.scheduleReconnect();
                }
            }

            // A failed dial only emits error, never a connection-state change.
            onError: root.scheduleReconnect()

            parser: SplitParser {
                onRead: line => {
                    if (line === "")
                        return;
                    let msg;
                    try {
                        msg = JSON.parse(line);
                    } catch (e) {
                        console.warn("Niri: unparseable event:", line);
                        return;
                    }
                    if (msg.WorkspacesChanged)
                        root.streamSynced = true;
                    root.handleEvent(msg);
                }
            }
        }
    }

    property bool tearingDown: false

    function scheduleReconnect(): void {
        if (reconnect.running || tearingDown)
            return;
        streamSynced = false;
        reconnect.interval = retryDelay;
        retryDelay = Math.min(retryDelay * 2, 10000);
        reconnect.start();
    }

    Timer {
        id: reconnect

        onTriggered: {
            if (root.connected)
                return;
            // Destroying the dead socket may emit its own disconnect; that must
            // not queue another retry that would kill the new connection.
            root.tearingDown = true;
            streamLoader.active = false;
            root.tearingDown = false;
            streamLoader.active = Qt.binding(() => root.available);
        }
    }

    function sortWorkspaces(list: var): var {
        return list.slice().sort((a, b) => a.output === b.output ? a.idx - b.idx : (a.output ?? "").localeCompare(b.output ?? ""));
    }

    function handleEvent(msg: var): void {
        const type = Object.keys(msg)[0];
        const ev = msg[type];

        switch (type) {
        case "Ok":
            // Reply to the EventStream request itself.
            break;
        case "WorkspacesChanged":
            workspaces = sortWorkspaces(ev.workspaces);
            break;
        case "WorkspaceActivated":
            {
                const target = workspaces.find(w => w.id === ev.id);
                if (!target)
                    break;
                workspaces = workspaces.map(w => {
                    const c = Object.assign({}, w);
                    if (c.output === target.output)
                        c.is_active = c.id === ev.id;
                    if (ev.focused)
                        c.is_focused = c.id === ev.id;
                    return c;
                });
                break;
            }
        case "WorkspaceActiveWindowChanged":
            workspaces = workspaces.map(w => w.id === ev.workspace_id ? Object.assign({}, w, {
                    active_window_id: ev.active_window_id
                }) : w);
            break;
        case "WorkspaceUrgencyChanged":
            workspaces = workspaces.map(w => w.id === ev.id ? Object.assign({}, w, {
                    is_urgent: ev.urgent
                }) : w);
            break;
        case "WindowsChanged":
            {
                const map = {};
                let focus = null;
                for (const w of ev.windows) {
                    map[w.id] = w;
                    if (w.is_focused)
                        focus = w.id;
                }
                windows = map;
                focusedWindowId = focus;
                break;
            }
        case "WindowOpenedOrChanged":
            {
                const map = Object.assign({}, windows);
                map[ev.window.id] = ev.window;
                windows = map;
                if (ev.window.is_focused)
                    focusedWindowId = ev.window.id;
                break;
            }
        case "WindowClosed":
            {
                const map = Object.assign({}, windows);
                delete map[ev.id];
                windows = map;
                if (focusedWindowId === ev.id)
                    focusedWindowId = null;
                break;
            }
        case "WindowFocusChanged":
            focusedWindowId = ev.id ?? null;
            break;
        case "OverviewOpenedOrClosed":
            overviewOpen = ev.is_open;
            break;
        case "KeyboardLayoutsChanged":
            keyboardLayouts = ev.keyboard_layouts.names;
            keyboardLayoutIndex = ev.keyboard_layouts.current_idx;
            break;
        case "KeyboardLayoutSwitched":
            keyboardLayoutIndex = ev.idx;
            break;
        default:
            // Window layouts, urgency, casts, screenshots, config reloads: not
            // mirrored yet. Add a case here when something needs them.
            break;
        }
    }

    // One socket per request; it destroys itself after the reply.
    Component {
        id: requestSocket

        Socket {
            id: sock

            required property string body
            required property var callback

            path: root.socketPath
            connected: true

            onConnectedChanged: {
                if (connected) {
                    write(body + "\n");
                    flush();
                }
            }

            onError: e => {
                console.warn("Niri: request failed:", body, e);
                sock.destroy();
            }

            parser: SplitParser {
                onRead: line => {
                    let reply = null;
                    try {
                        reply = JSON.parse(line);
                    } catch (e) {}
                    if (reply && reply.Err)
                        console.warn("Niri:", sock.body, "->", reply.Err);
                    if (typeof sock.callback === "function")
                        sock.callback(reply);
                    sock.connected = false;
                    sock.destroy();
                }
            }
        }
    }
}
