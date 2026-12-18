pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Which panel is open, and on which screen. One panel is open at a time across
// all screens. Hover, clicks, keybinds and IPC all go through here.
//
//   qs ipc call panels toggle launcher
//   qs ipc call panels open session
//   qs ipc call panels close
//   qs ipc call panels peek top
//   qs ipc call panels list
Singleton {
    id: root

    // Open panel id ("" when none) and the output it is open on.
    property var selection: null
    readonly property string current: selection?.id ?? ""
    readonly property string screenName: selection?.screen ?? ""

    readonly property bool anyOpen: current !== ""

    readonly property var edgeNames: ["top", "bottom", "left", "right"]

    // The edge hosting panel `id`, or "" if no edge lists it or the panel's
    // module is turned off (a config section of the same name with
    // `enabled: false`, e.g. notifications.enabled).
    function edgeOf(id: string): string {
        if (Config[id]?.enabled === false)
            return "";
        return edgeNames.find(e => Config.edges[e].panels.includes(id)) ?? "";
    }

    // Every panel id some edge hosts.
    function hosted(): var {
        const ids = [];
        for (const edge of edgeNames) {
            for (const id of Config.edges[edge].panels) {
                if (edgeOf(id) !== "" && !ids.includes(id))
                    ids.push(id);
            }
        }
        return ids;
    }

    // Screens that have edges (Config.edges.screens; empty = all).
    function allowedScreens(): var {
        const only = Config.edges.screens;
        return Quickshell.screens.filter(s => only.length === 0 || only.includes(s.name));
    }

    function resolveScreen(name: string): string {
        const allowed = allowedScreens();
        const wanted = name || Niri.focusedOutput;
        return (allowed.find(s => s.name === wanted) ?? allowed[0])?.name ?? "";
    }

    function open(id: string, screen: string): void {
        if (Lock.locked)
            return;
        if (edgeOf(id) === "") {
            console.warn(`Panels: no edge hosts panel "${id}"; add it to an edge's panels in Config.qml`);
            return;
        }
        const output = resolveScreen(screen ?? "");
        if (output === "")
            return;
        if (current !== id || screenName !== output)
            selection = { id, screen: output };
    }

    function close(): void {
        selection = null;
    }

    function toggle(id: string, screen: string): void {
        if (current === id)
            close();
        else
            open(id, screen);
    }

    // Reveal an edge's pill (as a tap on the edge would) on the focused screen.
    signal peekRequested(string edge, string screenName)

    function peek(edge: string): void {
        if (!edgeNames.includes(edge)) {
            console.warn(`Panels: no edge "${edge}" (use top, bottom, left or right)`);
            return;
        }
        peekRequested(edge, resolveScreen(""));
    }

    Connections {
        target: Quickshell
        function onScreensChanged(): void {
            if (root.anyOpen && !root.allowedScreens().some(screen => screen.name === root.screenName))
                root.close();
        }
    }

    function isOpen(id: string): bool {
        return current === id;
    }

    IpcHandler {
        target: "panels"

        function open(id: string): void {
            root.open(id, "");
        }
        function close(): void {
            root.close();
        }
        function toggle(id: string): void {
            root.toggle(id, "");
        }
        // Show an edge's pill for a moment: top, bottom, left or right.
        function peek(edge: string): void {
            root.peek(edge);
        }
        // The open panel's id, or "" when none is open.
        function current(): string {
            return root.current;
        }
        // Panel ids that can be opened.
        function list(): string {
            return root.hosted().join("\n");
        }
    }
}
