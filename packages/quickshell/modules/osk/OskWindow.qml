pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.modules.osk
import "layouts.js" as Layouts

// The on-screen keyboard: a bottom layer surface that never takes keyboard
// focus, so the focused window keeps receiving the keys it types. It slides up
// when Osk.visible is set (bottom-edge swipe in the edge overlay, or
// `qs ipc call osk toggle`) and the hide key in its bottom-right corner
// dismisses it. The window stays alive and is hidden rather than destroyed.
StyledWindow {
    id: root

    readonly property var eager: Osk

    readonly property ShellScreen target: Osk.screen
    readonly property real boardHeight: {
        const rows = Config.osk.extraKeys ? 5 : 4;
        const base = Math.min(Config.osk.maxHeight, (target?.height ?? 800) * Config.osk.heightFraction);
        return Math.round(base * rows / 4);
    }
    // Room above the board for the accent popup over the top row.
    readonly property real popupRoom: keys.rowHeight + Theme.spacing.md * 2
    readonly property bool shown: Osk.visible && !Lock.locked

    name: "osk"
    screen: target
    visible: shown || board.y < root.height
    anchors {
        bottom: true
        left: true
        right: true
    }
    implicitHeight: boardHeight + popupRoom
    // Reserve the board's height (not the popup room) so windows shrink above
    // the keyboard instead of being covered.
    exclusionMode: Config.osk.reserveSpace ? ExclusionMode.Normal : ExclusionMode.Ignore
    exclusiveZone: Config.osk.reserveSpace && shown ? boardHeight : 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    mask: Region {
        item: board

        Region {
            item: popup.visible ? popup : null
        }
    }

    function normalize(key: var): var {
        if (typeof key === "string")
            return { type: "char", text: key, shifted: key.toUpperCase(), width: 1 };
        return {
            type: key.type,
            text: key.text ?? "",
            shifted: key.shifted ?? key.text ?? "",
            page: key.page ?? "",
            label: key.label ?? "",
            width: key.width ?? 1
        };
    }

    // Normalized rows of the current page. Rebuilt only on page changes; shift
    // state reaches the keys through bindings.
    readonly property var rows: {
        const page = Layouts.pages[Osk.page] ?? Layouts.pages.letters;
        const all = Config.osk.extraKeys ? [Layouts.extraRow].concat(page) : page;
        return all.map(row => row.map(key => normalize(key)));
    }

    StyledRect {
        id: board

        width: parent.width
        height: root.boardHeight
        y: root.shown ? root.height - height : root.height
        color: Theme.color.background

        Behavior on y {
            Anim {
                duration: Theme.anim.normal
            }
        }

        // Swallow taps between keys so they don't reach whatever is below.
        TapHandler {
            onTapped: Osk.closePopup()
        }

        // Hairline along the tray's top edge, where it meets the windows above.
        StyledRect {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Theme.border.width
            color: Theme.border.color
        }

        Column {
            id: keys

            readonly property int units: 11
            readonly property real gap: Theme.spacing.xs * 1.5
            readonly property real areaWidth: Math.min(board.width - Theme.spacing.md * 2, Config.osk.maxWidth)
            readonly property real unit: (areaWidth - gap * (units - 1)) / units
            readonly property real rowHeight: (board.height - Theme.spacing.md * 2 - gap * (root.rows.length - 1)) / Math.max(1, root.rows.length)

            anchors.centerIn: parent
            spacing: gap

            Repeater {
                model: root.rows

                Row {
                    id: row

                    required property var modelData

                    anchors.horizontalCenter: parent?.horizontalCenter
                    spacing: keys.gap

                    Repeater {
                        model: row.modelData

                        OskKey {
                            required property var modelData

                            spec: modelData
                            width: keys.unit * modelData.width + keys.gap * (modelData.width - 1)
                            height: keys.rowHeight
                        }
                    }
                }
            }
        }
    }

    // Accented variants of a long-pressed key, centred over it: a floating
    // surface with a hairline border and popup elevation.
    Elevation {
        target: popup
        level: Theme.elevation.popup
    }

    StyledRect {
        id: popup

        readonly property Item anchor: Osk.popupAnchor
        readonly property point at: anchor ? anchor.mapToItem(root.contentItem, 0, 0) : Qt.point(0, 0)

        visible: anchor !== null && Osk.popupAlts.length > 0 && root.shown
        width: altRow.implicitWidth + Theme.spacing.sm * 2
        height: keys.rowHeight + Theme.spacing.sm * 2
        x: Math.max(0, Math.min(root.width - width, at.x + (anchor?.width ?? 0) / 2 - width / 2))
        y: Math.max(0, at.y - height - Theme.spacing.xs)
        radius: Theme.radius.md
        color: Theme.color.surface
        border.color: Theme.border.color
        border.width: Theme.border.width

        Row {
            id: altRow

            anchors.centerIn: parent
            spacing: keys.gap

            Repeater {
                model: Osk.popupAlts

                OskKey {
                    required property string modelData

                    spec: ({ type: "char", text: modelData, shifted: modelData, width: 1 })
                    fixedChar: modelData
                    width: keys.unit
                    height: keys.rowHeight
                }
            }
        }
    }
}
