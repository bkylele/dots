import QtQuick
import Quickshell
import Quickshell.Wayland
// Captures the first screen to $SHOT_OUT (PNG) without touching the clipboard.
ShellRoot {
    PanelWindow {
        screen: Quickshell.screens[0]
        anchors { top: true; left: true }
        implicitWidth: 1; implicitHeight: 1
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        mask: Region {}
        ScreencopyView {
            id: view
            width: Quickshell.screens[0].width; height: Quickshell.screens[0].height
            captureSource: Quickshell.screens[0]
            paintCursor: false
            onHasContentChanged: if (hasContent) Qt.callLater(() => view.grabToImage(r => { r.saveToFile(Quickshell.env("SHOT_OUT")); console.log("SAVED"); Qt.quit() }))
        }
    }
    Timer { interval: 4000; running: true; onTriggered: { console.log("TIMEOUT"); Qt.quit() } }
}
