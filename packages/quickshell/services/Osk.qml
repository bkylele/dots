pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// On-screen keyboard state and key injection. The keyboard window
// (modules/osk/OskWindow.qml) draws from this; the edge overlay opens it on a swipe
// up from the bottom edge. It never opens by itself.
//
// Keys are typed with wtype, which uses the virtual-keyboard Wayland protocol.
// Characters are sent as keysyms, so the typed character doesn't depend on
// the active xkb layout. Each tap is one wtype run.
//
// Keys with a latched Ctrl, Alt or Super go through dotool instead, a uinput
// keyboard kept running while the OSK is open. niri hands virtual-keyboard
// input straight to the focused window without checking its keybinds, so
// wtype's Super+T reaches the app and never opens anything; a uinput device is
// a real keyboard to niri, so its binds fire. dotool needs write access to
// /dev/uinput (NixOS: hardware.uinput.enable and the "uinput" group); without
// it, combos fall back to wtype, which still works for app shortcuts.
//
// Both kinds of key share one queue, so fast typing keeps its order.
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
    readonly property bool shifted: (shiftMode > 0 || shiftHeld) && page === "letters"
    // Ctrl, Alt and Super (logo) latch for the next key, like Shift's single tap.
    property bool ctrl: false
    property bool alt: false
    property bool logo: false

    // Modifier keys held down, like on a real keyboard: every key typed while
    // one is held gets it, and its release then does nothing. Pressed and
    // released with no key in between, it counts as a tap (the latches above).
    property bool shiftHeld: false
    property bool ctrlHeld: false
    property bool altHeld: false
    property bool logoHeld: false
    readonly property bool ctrlOn: ctrl || ctrlHeld
    readonly property bool altOn: alt || altHeld
    readonly property bool logoOn: logo || logoHeld
    // Modifiers a key was typed with while held, by key type ("shift", "ctrl",
    // "alt", "super"), so their release isn't taken for a tap.
    property var usedWhileHeld: ({})

    // Characters long-pressed for accents: the popup in the keyboard window.
    property var popupAlts: []
    property Item popupAnchor: null

    property var queue: []

    function show(screen: string): void {
        if (!Config.osk.enabled || Lock.locked)
            return;
        screenName = screen || Niri.focusedOutput || "";
        uinputOk = true;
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
        shiftHeld = false;
        ctrlHeld = false;
        altHeld = false;
        logoHeld = false;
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

    // A modifier key ("shift" | "ctrl" | "alt" | "super") went down or up.
    function holdMod(name: string, down: bool): void {
        if (down)
            usedWhileHeld[name] = false;
        switch (name) {
        case "shift": shiftHeld = down; break;
        case "ctrl": ctrlHeld = down; break;
        case "alt": altHeld = down; break;
        case "super": logoHeld = down; break;
        }
    }

    // Whether a key was typed while this modifier was held (its release is
    // then not a tap).
    function heldModUsed(name: string): bool {
        return usedWhileHeld[name] === true;
    }

    function markHeldUsed(): void {
        if (shiftHeld)
            usedWhileHeld.shift = true;
        if (ctrlHeld)
            usedWhileHeld.ctrl = true;
        if (altHeld)
            usedWhileHeld.alt = true;
        if (logoHeld)
            usedWhileHeld.super = true;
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
        markHeldUsed();
        const mods = [];
        if (ctrlOn || altOn || logoOn) {
            // Shortcuts want the base keysym plus Shift (Ctrl+Shift+C, not Ctrl+C
            // on "C"), so apps match them as they would a real keyboard.
            const lower = ch.toLowerCase();
            if (lower !== ch) {
                mods.push("shift");
                ch = lower;
            }
        }
        send(mods, keysym(ch), xkbName(ch), true);
        consumeLatches(false);
    }

    // Types a named key: BackSpace, Return, Tab, Escape, Left, Right, Up,
    // Down, Home, End, space (X keysym names). A held Shift applies (Shift+Left
    // selects); a latched one is kept for the next letter instead.
    function typeKey(name: string): void {
        closePopup();
        markHeldUsed();
        send(shiftHeld ? ["shift"] : [], name, name, true);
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

    // An X keysym name for a character. Lowercase letters and digits are their
    // own names; everything else uses the Unicode form (U+002D -> "U2D"),
    // which xkbcommon maps back to the Latin-1 keysym where one exists.
    // Capitals must too: wtype looks names up case-insensitively, so "-k H"
    // types "h" while "-k U48" types "H".
    function keysym(ch: string): string {
        if (/^[a-z0-9]$/.test(ch))
            return ch;
        if (ch === " ")
            return "space";
        return "U" + ch.codePointAt(0).toString(16).toUpperCase();
    }

    // The xkb keysym name dotool looks the character up by (in the US layout
    // it assumes), or "" when it has none and the key must go through wtype.
    readonly property var punctuation: ({
        " ": "space", "-": "minus", "=": "equal", "[": "bracketleft", "]": "bracketright",
        "\\": "backslash", ";": "semicolon", "'": "apostrophe", ",": "comma", ".": "period",
        "/": "slash", "`": "grave", "!": "exclam", "@": "at", "#": "numbersign",
        "$": "dollar", "%": "percent", "^": "asciicircum", "&": "ampersand", "*": "asterisk",
        "(": "parenleft", ")": "parenright", "_": "underscore", "+": "plus",
        "{": "braceleft", "}": "braceright", "|": "bar", ":": "colon", "\"": "quotedbl",
        "<": "less", ">": "greater", "?": "question", "~": "asciitilde"
    })

    function xkbName(ch: string): string {
        if (/^[a-z0-9]$/.test(ch))
            return ch;
        return punctuation[ch] ?? "";
    }

    // Space-bar trackpad: one plain arrow key per step of finger travel. It
    // leaves the modifier latches alone, so they still apply to the next key.
    function moveCursor(name: string): void {
        closePopup();
        send([], name, name, false);
    }

    // Queues one key. `sym` is the wtype keysym, `xkb` the keysym name dotool
    // uses ("" if it has none); `extraMods` are wtype modifier names.
    function send(extraMods: var, sym: string, xkb: string, useLatches: bool): void {
        const mods = Array.from(extraMods);
        if (useLatches && ctrlOn)
            mods.push("ctrl");
        if (useLatches && altOn)
            mods.push("alt");
        if (useLatches && logoOn)
            mods.push("logo");

        let job;
        const combo = mods.some(m => m !== "shift");
        if (combo && xkb !== "" && uinput.running) {
            // dotool chord: "key super+ctrl+x:t" (its modifier for logo is super).
            const prefix = mods.map(m => m === "logo" ? "super" : m).join("+");
            job = { dotool: `key ${prefix}+x:${xkb}` };
        } else {
            const argv = ["wtype"];
            for (const m of mods)
                argv.push("-M", m);
            argv.push("-k", sym);
            for (const m of mods.slice().reverse())
                argv.push("-m", m);
            job = { wtype: argv };
        }
        // Drop input that piles up behind a stuck wtype rather than replaying
        // a burst of stale keys later.
        if (queue.length < 64)
            queue = queue.concat([job]);
        runNext();
    }

    function runNext(): void {
        if (typer.running || uinputGap.running || queue.length === 0)
            return;
        const job = queue[0];
        queue = queue.slice(1);
        if (job.dotool) {
            uinput.write(job.dotool + "\n");
            // dotool presses, holds (8 ms) and releases on its own; leave it
            // time to finish before the next key so the two can't interleave.
            uinputGap.restart();
        } else {
            typer.command = job.wtype;
            typer.running = true;
        }
    }

    Process {
        id: typer

        onExited: (code, status) => {
            if (code !== 0)
                console.warn(`Osk: ${JSON.stringify(command)} exited with ${code} (is wtype installed?)`);
            Qt.callLater(root.runNext);
        }
    }

    // False once dotool has failed since the keyboard was last opened (no
    // /dev/uinput access, or not installed); show() tries again.
    property bool uinputOk: true

    Process {
        id: uinput

        command: ["dotool"]
        stdinEnabled: true
        running: root.visible && root.uinputOk

        stderr: SplitParser {
            onRead: line => console.warn(`Osk: ${line}`)
        }
        onExited: (code, status) => {
            if (!root.visible)
                return;
            root.uinputOk = false;
            console.warn(`Osk: dotool exited with ${code}. Ctrl/Alt/Super combos fall back to wtype, which niri's keybinds ignore. dotool needs write access to /dev/uinput (NixOS: hardware.uinput.enable = true and the "uinput" group).`);
        }
    }

    Timer {
        id: uinputGap

        interval: 30
        onTriggered: root.runNext()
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
