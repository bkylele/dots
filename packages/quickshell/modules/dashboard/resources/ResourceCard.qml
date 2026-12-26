import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

// A titled Card for the resource monitor: icon and title on the left, a muted
// `detail` and a bold `headline` on the right (fixed width, so changing digits
// don't shift the title), and the content below.
Card {
    id: root

    property string icon: ""
    property string title: ""
    property string detail: ""
    property string headline: ""
    // The widest headline, to reserve its width.
    property string headlineSample: "100%"
    property color accent: Theme.color.primary
    default property alias content: body.data
    property alias spacing: body.spacing

    implicitHeight: column.implicitHeight + Theme.spacing.sm * 2

    ColumnLayout {
        id: column

        anchors.fill: parent
        anchors.margins: Theme.spacing.sm
        spacing: Theme.spacing.xs

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.xs

            Icon {
                name: root.icon
                size: Theme.font.md
                color: root.accent
                visible: root.icon !== ""
            }

            SectionHeader {
                text: root.title
                Layout.fillWidth: true
            }

            StyledText {
                text: root.detail
                visible: root.detail !== ""
                font.pixelSize: Theme.font.sm
                color: Theme.color.textMuted
            }

            StyledText {
                text: root.headline
                visible: root.headline !== ""
                Layout.preferredWidth: headlineMetrics.advanceWidth
                horizontalAlignment: Text.AlignRight
                font.pixelSize: Theme.font.md
                font.weight: Font.DemiBold
            }
        }

        ColumnLayout {
            id: body

            Layout.fillWidth: true
            spacing: Theme.spacing.xs
        }
    }

    TextMetrics {
        id: headlineMetrics

        text: root.headlineSample
        font.family: Theme.font.family
        font.pixelSize: Theme.font.md
        font.weight: Font.DemiBold
    }
}
