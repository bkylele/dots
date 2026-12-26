import QtQuick
import Quickshell.Widgets
import qs.theme

// An image clipped to rounded corners, cropped to fill by default. It fades in
// once loaded and crossfades when `source` changes (the old image stays
// underneath until the new one is ready). Album art, notification images
// and other pictures all use it, so they round and animate the same way.
//
//   RoundedImage { source: Media.artUrl; radius: Theme.radius.lg; maxSourceSize: 512 }
ClippingRectangle {
    id: root

    property url source
    property int fillMode: Image.PreserveAspectCrop
    // Decode at most this many px on the long side (memory); 0: native size.
    property int maxSourceSize: 0

    // Whether a picture is on screen, and the loaded picture's aspect ratio
    // (width / height; 1 until known), for sizing the item to it.
    readonly property bool ready: front.status === Image.Ready || back.status === Image.Ready
    readonly property real aspect: front.status === Image.Ready && front.implicitHeight > 0
        ? front.implicitWidth / front.implicitHeight : 1

    // The image shown last; it stays underneath while the next one loads.
    property url previous

    color: "transparent"

    Image {
        id: back

        anchors.fill: parent
        source: root.previous
        fillMode: root.fillMode
        asynchronous: true
        sourceSize.width: root.maxSourceSize
        sourceSize.height: root.maxSourceSize
    }

    Image {
        id: front

        anchors.fill: parent
        source: root.source
        fillMode: root.fillMode
        asynchronous: true
        sourceSize.width: root.maxSourceSize
        sourceSize.height: root.maxSourceSize
        opacity: status === Image.Ready ? 1 : 0

        Behavior on opacity {
            Anim {
                duration: Theme.anim.slow
                curve: Theme.anim.curves.effects
            }
        }

        onOpacityChanged: {
            if (opacity === 1)
                root.previous = source;
        }
    }
}
