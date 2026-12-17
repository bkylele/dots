import QtQuick
import qs.theme

// A button with a text label. The label elides when the button is narrower
// than its text.
ButtonBase {
    id: root

    property alias text: label.text
    property alias font: label.font
    property alias textColor: label.color

    implicitWidth: label.implicitWidth + Theme.spacing.md * 2
    implicitHeight: Theme.size.button
    radius: Theme.radius.md
    tint: label.color
    Accessible.name: text

    StyledText {
        id: label

        anchors.fill: parent
        anchors.leftMargin: Theme.spacing.md
        anchors.rightMargin: Theme.spacing.md
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
    }
}
