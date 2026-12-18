import QtQuick
import qs.theme
import qs.components
import qs.services

// The time. Options: format (Qt date/time format; default per general.clock24h).
PillWidget {
    id: root

    property string format: ""

    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight

    StyledText {
        id: label

        text: root.vertical ? Time.format("hh\nmm") : Time.format(root.format || Time.timeFormat)
        horizontalAlignment: Text.AlignHCenter
        font.weight: Font.Medium
    }
}
