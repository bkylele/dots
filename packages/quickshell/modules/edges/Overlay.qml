pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.theme
import qs.components
import qs.services

// One per screen: a transparent full-screen layer surface holding the four
// edge slots over a scrim. Input only reaches the slots' strips and pills —
// except while a panel is open, when the whole screen takes input so a click
// outside the panel closes it.
StyledWindow {
    id: win

    required property ShellScreen modelData

    readonly property bool open: !!modelData && Panels.selection?.screen === modelData.name
    readonly property var slots: [top, bottom, left, right]
    readonly property EdgeSlot openSlot: slots.find(s => s.target !== "") ?? null
    readonly property bool movingOut: slots.some(slot => slot.retiring)
    readonly property EdgeSlot retainedSlot: slots.find(slot => slot.retainingHover) ?? null

    onOpenChanged: {
        if (open)
            retainedSlot?.releaseHover();
    }

    name: "overlay"
    screen: modelData
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    // Overlay so panels also open over fullscreen windows.
    WlrLayershell.layer: WlrLayer.Overlay
    // Panels are modal: take the keyboard while one is open (Escape closes it,
    // and text fields work). niri still handles its own keybinds.
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    mask: Region {
        item: win.open || win.movingOut || win.retainedSlot ? fullArea : null

        Region {
            item: top.strip
        }
        Region {
            item: top.corridor
        }
        Region {
            item: top.morphItem
        }
        Region {
            item: bottom.strip
        }
        Region {
            item: bottom.corridor
        }
        Region {
            item: bottom.morphItem
        }
        Region {
            item: left.strip
        }
        Region {
            item: left.corridor
        }
        Region {
            item: left.morphItem
        }
        Region {
            item: right.strip
        }
        Region {
            item: right.corridor
        }
        Region {
            item: right.morphItem
        }
        Region {
            item: oskSwipeLeft
        }
        Region {
            item: oskSwipeRight
        }
        Region {
            item: overviewCorner
        }
        // Leave niri's 1×1 hot corner pixel to niri: an overlay surface over
        // it would stop the mouse hot corner from opening the overview.
        Region {
            x: 0
            y: 0
            width: overviewCorner.width > 0 ? 1 : 0
            height: overviewCorner.width > 0 ? 1 : 0
            intersection: Intersection.Subtract
        }
    }

    Item {
        id: fullArea

        anchors.fill: parent

        // A layer-shell focus change can clear hover without pointer motion.
        // Keep receiving motion until the mouse actually leaves the edge.
        HoverHandler {
            blocking: false
            onPointChanged: {
                const slot = win.retainedSlot;
                if (hovered && slot && !slot.containsEdgePoint(point.position.x, point.position.y))
                    slot.releaseHover();
            }
        }
    }

    // Dims the screen behind a panel; clicking it closes the panel.
    StyledRect {
        anchors.fill: parent
        color: Theme.color.scrim
        opacity: win.open && (win.openSlot?.panel?.dim ?? true) ? Theme.scrimOpacity : 0

        Behavior on opacity {
            Anim {
                duration: win.open ? Theme.anim.slow : Theme.anim.exit
                curve: Theme.anim.curves.effects
            }
        }

    }

    MouseArea {
        anchors.fill: parent
        enabled: win.open
        acceptedButtons: Qt.AllButtons
        onClicked: mouse => {
            const slot = win.openSlot;
            if (mouse.source === Qt.MouseEventNotSynthesized && slot?.containsEdgePoint(mouse.x, mouse.y))
                slot.retainHover();
            Panels.close();
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: win.open
        onActivated: {
            const panel = win.openSlot?.panel;
            if (!panel || !panel.handleEscape())
                Panels.close();
        }
    }

    Slot {
        id: top
        edge: "top"
    }
    Slot {
        id: bottom
        edge: "bottom"
    }
    Slot {
        id: left
        edge: "left"
    }
    Slot {
        id: right
        edge: "right"
    }

    // A swipe up from the bottom edge opens the on-screen keyboard. Touch
    // only. The middle of the edge, where the bottom slot's strip and pill
    // sit, is left out so the swipe that opens their panel never also opens
    // the keyboard: there is one zone on each side of it. The touch stays with
    // this surface after it leaves the thin zone, so the whole swipe is tracked.
    readonly property bool oskSwipeArmed: Config.osk.enabled && Config.osk.swipeToOpen && !Osk.visible && !win.open && !Lock.locked
    readonly property real oskGapStart: Math.min(bottom.strip.x, bottom.pillX) - Config.osk.swipeGapMargin
    readonly property real oskGapEnd: Math.max(bottom.strip.x + bottom.strip.width, bottom.pillX + bottom.pillW) + Config.osk.swipeGapMargin

    OskSwipeZone {
        id: oskSwipeLeft

        x: 0
        width: Math.max(0, win.oskGapStart)
    }
    OskSwipeZone {
        id: oskSwipeRight

        x: Math.min(win.width, win.oskGapEnd)
        width: Math.max(0, win.width - x)
    }

    // The touchscreen's version of niri's top-left hot corner: a swipe out
    // of the corner (any direction into the screen) toggles the overview.
    // Touch only; the mouse keeps niri's own hot corner.
    Item {
        id: overviewCorner

        readonly property bool armed: Config.edges.cornerOverviewSwipe && !win.open && !Lock.locked

        width: armed ? Config.edges.cornerSize : 0
        height: width

        DragHandler {
            target: null
            acceptedDevices: PointerDevice.TouchScreen
            // Each swipe toggles once, however far the finger goes after.
            property bool fired: false

            onActiveChanged: fired = false
            onActiveTranslationChanged: {
                const t = activeTranslation;
                if (active && !fired && Math.hypot(t.x, t.y) > Config.edges.cornerSwipeDistance) {
                    fired = true;
                    Niri.action("ToggleOverview");
                }
            }
        }
    }

    component OskSwipeZone: Item {
        y: win.height - height
        height: win.oskSwipeArmed ? Config.osk.swipeThickness : 0

        DragHandler {
            target: null
            acceptedDevices: PointerDevice.TouchScreen
            xAxis.enabled: false
            onActiveTranslationChanged: {
                if (active && activeTranslation.y < -Config.osk.swipeDistance)
                    Osk.show(win.modelData.name);
            }
        }
    }

    component Slot: EdgeSlot {
        anchors.fill: parent
        cfg: Config.edges[edge]
        screen: win.modelData
    }
}
