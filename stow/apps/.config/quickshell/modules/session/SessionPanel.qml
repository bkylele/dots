pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import qs.components
import qs.config
import qs.services
import qs.theme

Panel {
    id: root

    property var pendingAction: null
    readonly property int count: Config.session.actions.length
    readonly property int columns: Math.max(1, Math.min(count,
        Math.floor(((screen?.width ?? 500) - 2 * Theme.spacing.xl + Theme.spacing.sm)
            / (Theme.size.button + Theme.spacing.sm))))
    readonly property int rows: Math.max(1, Math.ceil(count / columns))

    placement: "center"
    implicitWidth: Math.max(2, columns) * Theme.size.button + (Math.max(2, columns) - 1) * Theme.spacing.sm + 2 * Theme.spacing.md
    implicitHeight: rows * Theme.size.button + (rows - 1) * Theme.spacing.sm + 2 * Theme.spacing.md

    function handleEscape(): bool {
        if (!pendingAction)
            return false;
        pendingAction = null;
        return true;
    }

    Grid {
        anchors.centerIn: parent
        columns: root.columns
        spacing: Theme.spacing.sm
        visible: !root.pendingAction

        Repeater {
            model: Config.session.actions

            ActionButton {
                required property var modelData

                label: modelData.label
                icon: modelData.icon
                onClicked: {
                    if (modelData.command.length === 1 && modelData.command[0] === "lock") {
                        Panels.close();
                        Session.run(modelData.command);
                    } else {
                        root.pendingAction = modelData;
                    }
                }
            }
        }
    }

    Row {
        anchors.centerIn: parent
        spacing: Theme.spacing.sm
        visible: !!root.pendingAction

        ActionButton {
            label: qsTr("Cancel")
            icon: "close"
            onClicked: root.pendingAction = null
        }

        ActionButton {
            label: qsTr("Confirm %1").arg(root.pendingAction?.label ?? "")
            icon: root.pendingAction?.icon || "check"
            active: true
            onClicked: {
                const action = root.pendingAction;
                Panels.close();
                if (action)
                    Session.run(action.command);
            }
        }
    }

    component ActionButton: IconButton {
        id: button

        required property string label

        width: implicitWidth
        height: implicitHeight
        idleColor: Theme.color.card
        centerGlyph: true
        Accessible.name: label

        HoverHandler { id: hover }

        ToolTip.visible: hover.hovered || button.activeFocus
        ToolTip.delay: 450
        ToolTip.text: label
    }
}
