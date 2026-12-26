import QtQuick
import qs.config
import qs.theme
import qs.components
import qs.services
import "layouts.js" as Layouts

// One key. Character keys type on release, so a long press can open the
// accent popup instead; Backspace and the arrows act on press and repeat while
// held. Holding the space bar turns it into a cursor trackpad. A TapHandler
// (not a MouseArea) per key lets several fingers type at once.
StyledRect {
    id: root

    // A normalized key from OskWindow.qml's normalize(): { type, text, shifted, page, label, width }.
    required property var spec
    // Types this exact character on tap instead of following `spec` (the
    // accent popup's keys).
    property string fixedChar: ""

    readonly property string type: fixedChar !== "" ? "char" : spec.type
    readonly property string character: fixedChar !== "" ? fixedChar : Osk.shifted ? spec.shifted : spec.text
    readonly property bool repeats: ["backspace", "left", "right", "up", "down"].includes(type)
    readonly property var alts: type === "char" && fixedChar === "" ? (Layouts.alts[spec.text.toLowerCase()] ?? []) : []
    readonly property bool active: (type === "shift" && Osk.shiftMode > 0) || (type === "ctrl" && Osk.ctrl) || (type === "alt" && Osk.alt) || (type === "super" && Osk.logo) || trackpad
    readonly property bool pressed: tap.pressed
    property bool held: false

    // Space bar held: finger travel moves the cursor (see trackpadMove()).
    property bool trackpad: false
    property point trackpadOrigin
    property int sentX: 0
    property int sentY: 0

    readonly property var icons: ({
        backspace: "backspace_outline",
        enter: "keyboard_return",
        shift: Osk.shiftMode === 2 ? "apple_keyboard_caps" : "apple_keyboard_shift",
        hide: "keyboard_close",
        tab: "keyboard_tab",
        left: "arrow_left",
        right: "arrow_right",
        up: "arrow_up",
        down: "arrow_down",
        super: "microsoft_windows"
    })
    readonly property var labels: ({
        esc: "Esc",
        ctrl: "Ctrl",
        alt: "Alt",
        home: "Home",
        end: "End",
        space: ""
    })

    radius: Theme.radius.sm
    color: active ? Theme.color.primary : type === "char" || type === "space" ? Theme.color.surface : Theme.color.cardHigh
    Accessible.role: Accessible.Button
    Accessible.name: type === "char" ? character : type === "page" ? spec.label : type

    function act(): void {
        switch (type) {
        case "char": Osk.typeChar(character); break;
        case "backspace": Osk.typeKey("BackSpace"); break;
        case "enter": Osk.typeKey("Return"); break;
        case "space": Osk.typeChar(" "); break;
        case "tab": Osk.typeKey("Tab"); break;
        case "esc": Osk.typeKey("Escape"); break;
        case "left": Osk.typeKey("Left"); break;
        case "right": Osk.typeKey("Right"); break;
        case "up": Osk.typeKey("Up"); break;
        case "down": Osk.typeKey("Down"); break;
        case "shift": Osk.tapShift(); break;
        case "ctrl": Osk.ctrl = !Osk.ctrl; break;
        case "alt": Osk.alt = !Osk.alt; break;
        case "super": Osk.logo = !Osk.logo; break;
        case "home": Osk.typeKey("Home"); break;
        case "end": Osk.typeKey("End"); break;
        case "page": Osk.setPage(spec.page); break;
        case "hide": Osk.hide(); break;
        }
    }

    TapHandler {
        id: tap

        // Keep the tap if the finger slides a little inside the key. The space
        // bar keeps the finger even after it leaves the key, so the trackpad
        // can follow it across the whole board.
        gesturePolicy: root.type === "space" ? TapHandler.ReleaseWithinBounds : TapHandler.WithinBounds
        // Long presses are timed below (holdTimer), so a slow tap still types.
        longPressThreshold: 3600

        onPressedChanged: {
            if (pressed) {
                root.held = false;
                if (root.fixedChar === "" && Osk.popupAnchor && Osk.popupAnchor !== root)
                    Osk.closePopup();
                if (root.repeats) {
                    root.act();
                    repeatTimer.interval = Config.osk.repeatDelay;
                    repeatTimer.start();
                } else if (root.alts.length > 0 || root.type === "space") {
                    holdTimer.start();
                }
            } else {
                holdTimer.stop();
                repeatTimer.stop();
                root.trackpad = false;
            }
        }
        onPointChanged: {
            if (root.trackpad)
                root.trackpadMove(point.position);
        }
        onTapped: {
            if (!root.repeats && !root.held)
                root.act();
        }
    }

    Timer {
        id: holdTimer

        interval: Config.osk.longPressDelay
        onTriggered: {
            root.held = true;
            if (root.type === "space") {
                root.trackpadOrigin = tap.point.position;
                root.sentX = 0;
                root.sentY = 0;
                root.trackpad = true;
            } else {
                Osk.openPopup(root, root.alts.map(a => Osk.shifted ? a.toUpperCase() : a));
            }
        }
    }

    // Sends one arrow key per cursorStepX / cursorStepY of travel from where
    // the hold began, catching up (or backing off) to the finger's position.
    function trackpadMove(pos: point): void {
        const stepsX = Math.trunc((pos.x - trackpadOrigin.x) / Config.osk.cursorStepX);
        const stepsY = Math.trunc((pos.y - trackpadOrigin.y) / Config.osk.cursorStepY);
        for (; sentX < stepsX; sentX++)
            Osk.moveCursor("Right");
        for (; sentX > stepsX; sentX--)
            Osk.moveCursor("Left");
        for (; sentY < stepsY; sentY++)
            Osk.moveCursor("Down");
        for (; sentY > stepsY; sentY--)
            Osk.moveCursor("Up");
    }

    Timer {
        id: repeatTimer

        repeat: true
        onTriggered: {
            root.act();
            interval = Config.osk.repeatInterval;
        }
    }

    // Press overlay.
    StyledRect {
        anchors.fill: parent
        radius: root.radius
        color: Theme.alpha(root.active ? Theme.color.primaryText : Theme.color.text, root.pressed || (root.held && Osk.popupAnchor === root) ? Theme.pressOpacity : 0)
    }

    Icon {
        anchors.centerIn: parent
        visible: root.trackpad || root.type in root.icons
        name: root.trackpad ? "cursor_move" : root.icons[root.type] ?? ""
        size: Math.round(Math.min(root.height * 0.4, Theme.size.icon * 1.4))
        color: root.active ? Theme.color.primaryText : Theme.color.text
    }

    StyledText {
        anchors.centerIn: parent
        visible: !root.trackpad && !(root.type in root.icons)
        text: root.type === "char" ? root.character : root.type === "page" ? root.spec.label : root.labels[root.type] ?? ""
        font.pixelSize: root.type === "char" ? Math.round(Math.min(root.height * 0.42, Theme.font.xl)) : Theme.font.md
        color: root.active ? Theme.color.primaryText : Theme.color.text
    }

    // Marks keys that have accents, like GNOME's corner dot.
    Rectangle {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: Theme.spacing.xs
        width: 4
        height: 4
        radius: 2
        visible: root.alts.length > 0
        color: Theme.color.textDim
    }
}
