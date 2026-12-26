pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// On-screen keyboard state and key injection. The keyboard window
// (modules/osk/OskWindow.qml) draws from this; the edge overlay opens it on a swipe
// up from the bottom edge. It never opens by itself.
//
// Keys are typed with wtype, which uses the virtual-keyboard Wayland protocol
// (niri supports it; no uinput or daemon needed). Characters are sent as
// keysyms, so the typed character doesn't depend on the active xkb layout.
// Each tap is one wtype run; runs are queued so fast typing keeps its order.
//
//   qs ipc call osk toggle
//   qs ipc call osk open
//   qs ipc call osk close
//   qs ipc call osk status
Singleton {
    id: root

    // Shown, and the output it is shown on.
    property bool visible: false
    property string screenName: ""
    readonly property ShellScreen screen: Quickshell.screens.find(s => s.name === screenName) ?? Niri.focusedScreen

    // "letters" | "symbols" | "more" (see modules/osk/layouts.js).
    property string page: "letters"
    // 0 off, 1 next key only (one tap), 2 caps lock (double tap).
    property int shiftMode: 0
    readonly property bool shifted: shiftMode > 0 && page === "letters"
    // Ctrl, Alt and Super (logo) latch for the next key, like Shift's single tap.
    property bool ctrl: false
    property bool alt: false
    property bool logo: false

    // Characters long-pressed for accents: the popup in the keyboard window.
    property var popupAlts: []
    property Item popupAnchor: null

    property var queue: []

    function show(screen: string): void {
        if (!Config.osk.enabled || Lock.locked)
            return;
        screenName = screen || Niri.focusedOutput || "";
        visible = true;
    }

    function hide(): void {
        visible = false;
        closePopup();
        page = "letters";
        shiftMode = 0;
        ctrl = false;
        alt = false;
        logo = false;
    }

    function toggle(screen: string): void {
        if (visible)
            hide();
        else
            show(screen);
    }

    // --- Shift: one tap latches for one key, a double tap locks, a tap while
    // latched or locked turns it off (GNOME's behaviour). ---
    function tapShift(): void {
        if (shiftMode === 0) {
            shiftMode = 1;
            doubleTap.restart();
        } else if (shiftMode === 1 && doubleTap.running) {
            shiftMode = 2;
            doubleTap.stop();
        } else {
            shiftMode = 0;
        }
    }

    function setPage(name: string): void {
        page = name;
        closePopup();
    }

    function openPopup(anchor: Item, alts: var): void {
        popupAnchor = anchor;
        popupAlts = alts;
    }

    function closePopup(): void {
        popupAlts = [];
        popupAnchor = null;
    }

    // Types one character (already in its shifted form when Shift is on).
    function typeChar(ch: string): void {
        if (ch === "")
            return;
        closePopup();
        const mods = [];
        if (ctrl || alt || logo) {
            // Shortcuts want the base keysym plus Shift (Ctrl+Shift+C, not Ctrl+C
            // on "C"), so apps match them as they would a real keyboard.
            const lower = ch.toLowerCase();
            if (lower !== ch) {
                mods.push("shift");
                ch = lower;
            }
        }
        send(mods, keysym(ch), true);
        consumeLatches(false);
    }

    // Types a named key: BackSpace, Return, Tab, Escape, Left, Right, Up,
    // Down, Home, End, space (X keysym names).
    function typeKey(name: string): void {
        closePopup();
        send([], name, true);
        // Editing and navigation keep a one-tap Shift for the next letter,
        // but a latched Ctrl/Alt/Super is used up (Ctrl+Backspace, Alt+Left, ...).
        consumeLatches(/^(BackSpace|Left|Right|Up|Down|Home|End)$/.test(name));
    }

    function consumeLatches(keepShift: bool): void {
        if (shiftMode === 1 && !keepShift)
            shiftMode = 0;
        ctrl = false;
        alt = false;
        logo = false;
    }

    // An X keysym name for a character. Plain letters and digits are their own
    // names; everything else uses the Unicode form (U+002D -> "U2D"), which
    // xkbcommon maps back to the Latin-1 keysym where one exists.
    function keysym(ch: string): string {
        if (/^[A-Za-z0-9]$/.test(ch))
            return ch;
        if (ch === " ")
            return "space";
        return "U" + ch.codePointAt(0).toString(16).toUpperCase();
    }

    // Space-bar trackpad: one plain arrow key per step of finger travel. It
    // leaves the modifier latches alone, so they still apply to the next key.
    function moveCursor(name: string): void {
        closePopup();
        send([], name, false);
    }

    function send(extraMods: var, sym: string, useLatches: bool): void {
        const mods = Array.from(extraMods);
        if (useLatches && ctrl)
            mods.push("ctrl");
        if (useLatches && alt)
            mods.push("alt");
        if (useLatches && logo)
            mods.push("logo");
        const argv = ["wtype"];
        for (const m of mods)
            argv.push("-M", m);
        argv.push("-k", sym);
        for (const m of mods.slice().reverse())
            argv.push("-m", m);
        // Drop input that piles up behind a stuck wtype rather than replaying
        // a burst of stale keys later.
        if (queue.length < 64)
            queue = queue.concat([argv]);
        runNext();
    }

    function runNext(): void {
        if (typer.running || queue.length === 0)
            return;
        typer.command = queue[0];
        queue = queue.slice(1);
        typer.running = true;
    }

    Process {
        id: typer

        onExited: (code, status) => {
            if (code !== 0)
                console.warn(`Osk: ${JSON.stringify(command)} exited with ${code} (is wtype installed?)`);
            Qt.callLater(root.runNext);
        }
    }

    Timer {
        id: doubleTap

        interval: 400
    }

    Connections {
        target: Lock

        function onLockedChanged(): void {
            if (Lock.locked)
                root.hide();
        }
    }

    IpcHandler {
        target: "osk"

        function open(): void {
            root.show("");
        }
        function close(): void {
            root.hide();
        }
        function toggle(): void {
            root.toggle("");
        }
        function status(): string {
            return root.visible ? `open on ${root.screenName}` : "closed";
        }
    }
}
