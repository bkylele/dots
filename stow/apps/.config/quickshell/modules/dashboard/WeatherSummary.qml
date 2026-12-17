import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

// Current weather, read from the Weather service (which does the fetching).
Item {
    id: root

    property bool compact: false

    implicitWidth: 220
    implicitHeight: 58

    Ref { service: Weather }

    RowLayout {
        anchors.centerIn: parent
        width: Math.min(implicitWidth, root.width)
        spacing: root.compact ? Theme.spacing.xs : Theme.spacing.md

        Icon {
            name: Weather.icon
            size: root.compact ? Theme.font.lg : Theme.font.xl
            color: Theme.color.accent
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            StyledText {
                Layout.fillWidth: true
                text: root.compact ? `${Weather.temperature}  ${Weather.condition}` : Weather.temperature
                font.pixelSize: root.compact ? Theme.font.sm + 1 : Theme.font.lg + 1
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            StyledText {
                Layout.fillWidth: true
                visible: !root.compact
                text: Weather.condition
                color: Theme.color.textMuted
                font.pixelSize: Theme.font.xs + 1
                elide: Text.ElideRight
            }
            StyledText {
                Layout.fillWidth: true
                text: Weather.location
                color: Theme.color.textDim
                font.pixelSize: Theme.font.xs + 1
                elide: Text.ElideRight
            }
        }
    }
}
