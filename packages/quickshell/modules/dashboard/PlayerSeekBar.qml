import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

// Elapsed time, a draggable seek slider and the track length. While dragging,
// the slider shows the pointer; the seek is sent shortly after the pointer
// pauses (and at the end of the drag), so the player isn't flooded.
RowLayout {
    id: root

    property bool scrubbing: false
    property real scrub: 0

    readonly property real length: Media.length
    readonly property real shown: scrubbing ? scrub * length : Math.min(Media.position, length)

    function format(seconds: real): string {
        const total = Math.max(0, Math.floor(seconds));
        const h = Math.floor(total / 3600);
        const m = Math.floor(total / 60) % 60;
        const s = total % 60;
        const pad = n => (n < 10 ? "0" : "") + n;
        return h > 0 ? `${h}:${pad(m)}:${pad(s)}` : `${m}:${pad(s)}`;
    }

    spacing: Theme.spacing.sm

    // Widest the text can get, so the slider doesn't resize as it ticks.
    TextMetrics {
        id: metrics

        font: elapsed.font
        text: root.length >= 3600 ? "0:00:00" : "00:00"
    }

    StyledText {
        id: elapsed

        Layout.preferredWidth: metrics.advanceWidth
        horizontalAlignment: Text.AlignRight
        font.pixelSize: Theme.font.sm
        color: Theme.color.textMuted
        text: root.format(root.shown)
    }

    Slider {
        id: slider

        Layout.fillWidth: true
        disabled: !Media.canSeek
        value: root.scrubbing ? root.scrub : root.length > 0 ? Media.position / root.length : 0
        onMoved: v => {
            root.scrub = v;
            root.scrubbing = true;
            commit.restart();
        }
    }

    StyledText {
        Layout.preferredWidth: metrics.advanceWidth
        font.pixelSize: Theme.font.sm
        color: Theme.color.textMuted
        text: root.length > 0 ? root.format(root.length) : "--:--"
    }

    Timer {
        id: commit

        interval: 120
        onTriggered: {
            Media.seek(root.scrub * root.length);
            root.scrubbing = false;
        }
    }
}
