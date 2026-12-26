import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.theme

// Header row of an app group in the history panel: app icon and name, a count
// chip, the time of the newest notice, a chevron that expands/collapses the
// group, and a button that clears the whole group.
StyledRect {
    id: root

    required property string app
    required property int count
    property var newest: null
    property bool expanded: false
    readonly property string icon: newest?.appIcon ?? ""

    signal toggled
    signal dismissed

    implicitHeight: Theme.size.button
    radius: Theme.radius.md
    color: toggle.containsMouse ? Theme.color.cardHigh : "transparent"

    MouseArea {
        id: toggle

        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.toggled()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.spacing.md
        anchors.rightMargin: Theme.spacing.xs
        spacing: Theme.spacing.sm

        Image {
            Layout.preferredWidth: Theme.size.icon
            Layout.preferredHeight: Theme.size.icon
            visible: status === Image.Ready
            sourceSize.width: Theme.size.icon * 2
            sourceSize.height: Theme.size.icon * 2
            fillMode: Image.PreserveAspectFit
            source: root.icon.startsWith("image://") || root.icon.startsWith("file://") || root.icon.startsWith("/")
                ? root.icon : root.icon ? Quickshell.iconPath(root.icon, true) : ""
        }

        StyledText {
            Layout.fillWidth: true
            text: root.app || qsTr("Notification")
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        StyledRect {
            implicitWidth: Math.max(height, countLabel.implicitWidth + Theme.spacing.sm * 2)
            implicitHeight: countLabel.implicitHeight + Theme.spacing.xs
            radius: height / 2
            color: Theme.color.cardHigh

            StyledText {
                id: countLabel

                anchors.centerIn: parent
                text: root.count
                color: Theme.color.textMuted
                font.pixelSize: Theme.font.sm
                font.weight: Font.DemiBold
            }
        }

        StyledText {
            text: root.newest?.time ? Qt.formatTime(new Date(root.newest.time), Qt.locale().timeFormat(Locale.ShortFormat)) : ""
            color: Theme.color.textDim
            font.pixelSize: Theme.font.sm
        }

        Icon {
            name: "chevron_down"
            color: Theme.color.textMuted
            rotation: root.expanded ? 180 : 0

            Behavior on rotation {
                Anim {
                    curve: Theme.anim.curves.emphasized
                }
            }
        }

        IconButton {
            icon: "close"
            iconSize: Theme.size.icon * 0.8
            Layout.preferredWidth: Theme.size.button * 0.8
            Layout.preferredHeight: Theme.size.button * 0.8
            Accessible.name: qsTr("Clear notifications from %1").arg(root.app)
            onClicked: root.dismissed()
        }
    }
}
