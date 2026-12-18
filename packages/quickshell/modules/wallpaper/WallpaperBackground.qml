import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services
import qs.theme

// A click-through background surface on each output. Selecting a wallpaper
// changes the image directly, without starting an external wallpaper daemon.
Variants {
    model: Quickshell.screens

    StyledWindow {
        required property ShellScreen modelData

        name: "wallpaper"
        screen: modelData
        visible: Wallpaper.currentUrl !== ""
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}

        Rectangle {
            anchors.fill: parent
            color: Theme.color.background
        }

        Image {
            anchors.fill: parent
            source: Wallpaper.currentUrl
            fillMode: Wallpaper.fillMode
            sourceSize: Qt.size((modelData?.width ?? 0) * 2, (modelData?.height ?? 0) * 2)
            asynchronous: true
            cache: true
            smooth: true
        }
    }
}
