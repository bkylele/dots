import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

// "mute button + label + slider + percentage" row for any audio level. The
// owner writes `value`/`muted` back through moved/toggled. `iconSource` (a
// file path) replaces the glyph, e.g. for an app icon. With `subtitle` set the
// label becomes a two-line block.
RowLayout {
    id: root

    property string icon: "volume_high"
    property url iconSource: ""
    property string label: ""
    property string subtitle: ""
    property real value: 0
    property bool muted: false
    property bool disabled: false
    // False for levels without a mute (brightness): the icon is inert.
    property bool canMute: true
    property string muteName: qsTr("Mute")

    signal moved(real value)
    signal toggled

    spacing: Theme.spacing.sm

    IconButton {
        icon: root.iconSource.toString() !== "" ? "" : root.icon
        active: root.muted
        disabled: root.disabled || !root.canMute
        Accessible.name: root.muteName
        onClicked: root.toggled()

        Image {
            anchors.centerIn: parent
            width: Theme.size.icon
            height: width
            visible: root.iconSource.toString() !== ""
            source: root.iconSource
            sourceSize: Qt.size(width, width)
            fillMode: Image.PreserveAspectFit
            opacity: root.muted ? 0.4 : 1
        }
    }

    ColumnLayout {
        Layout.preferredWidth: root.label !== "" ? Math.max(Theme.size.icon * 4, root.width * 0.28) : 0
        visible: root.label !== ""
        spacing: 0

        StyledText {
            Layout.fillWidth: true
            text: root.label
            font.pixelSize: root.subtitle !== "" ? Theme.font.sm : Theme.font.md
            elide: Text.ElideRight
        }

        StyledText {
            Layout.fillWidth: true
            visible: root.subtitle !== ""
            text: root.subtitle
            color: Theme.color.textDim
            font.pixelSize: Theme.font.xs
            elide: Text.ElideRight
        }
    }

    Slider {
        Layout.fillWidth: true
        value: root.value
        disabled: root.disabled
        fill: root.muted ? Theme.color.textDim : Theme.color.primary
        onMoved: v => root.moved(v)
    }

    StyledText {
        Layout.preferredWidth: pct.advanceWidth
        horizontalAlignment: Text.AlignRight
        text: Math.round(root.value * 100) + "%"
        color: Theme.color.textMuted
    }

    TextMetrics {
        id: pct

        text: "100%"
        font.pixelSize: Theme.font.md
    }
}
