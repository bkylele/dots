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

    readonly property bool open: Panels.selection?.screen === modelData.name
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
                duration: Theme.anim.slow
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

    EdgeSlot {
        id: top

        anchors.fill: parent
        edge: "top"
        cfg: Config.edges.top
        screen: win.modelData
    }
    EdgeSlot {
        id: bottom

        anchors.fill: parent
        edge: "bottom"
        cfg: Config.edges.bottom
        screen: win.modelData
    }
    EdgeSlot {
        id: left

        anchors.fill: parent
        edge: "left"
        cfg: Config.edges.left
        screen: win.modelData
    }
    EdgeSlot {
        id: right

        anchors.fill: parent
        edge: "right"
        cfg: Config.edges.right
        screen: win.modelData
    }
}
