import QtQuick
import qs.theme

// Rounded album art that crossfades when `source` changes, with a music icon
// on a card tone while there is no art (or it can't be loaded).
Item {
    id: root

    property url source
    property real radius: Theme.radius.lg
    readonly property bool hasArt: image.ready

    StyledRect {
        anchors.fill: parent
        radius: root.radius
        color: Theme.color.cardHigh

        Icon {
            anchors.centerIn: parent
            name: "music_note"
            size: Math.round(root.width * 0.4)
            color: Theme.color.textDim
            opacity: root.hasArt ? 0 : 1

            Behavior on opacity {
                Anim {
                    duration: Theme.anim.normal
                }
            }
        }
    }

    RoundedImage {
        id: image

        anchors.fill: parent
        radius: root.radius
        source: root.source
        maxSourceSize: Math.ceil(Math.max(root.width, root.height) * 2)
    }

    // Hairline over the art, so light covers keep an edge on light panels.
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border.width: Theme.border.width
        border.color: Theme.border.color
    }
}
