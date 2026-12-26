import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

// Text for a number that changes: as wide as `sample` (the widest value it
// shows), right-aligned, so neighbours don't shift when the digits do.
StyledText {
    id: root

    property string sample: "100%"

    Layout.preferredWidth: metrics.advanceWidth
    horizontalAlignment: Text.AlignRight
    font.pixelSize: Theme.font.sm

    TextMetrics {
        id: metrics

        text: root.sample
        font.family: root.font.family
        font.pixelSize: root.font.pixelSize
        font.weight: root.font.weight
    }
}
