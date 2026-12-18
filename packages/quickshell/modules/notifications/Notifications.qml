pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.modules.notifications
import qs.config
import qs.services
import qs.theme

Variants {
    model: Quickshell.screens

    StyledWindow {
        id: win

        required property ShellScreen modelData
        property bool wantsKeyboard: false
        property bool keepVisibleForExit: false
        property real lastPopupHeight: 1
        readonly property bool hasPopups: Notifs.popups.length > 0
        readonly property bool atTop: !Config.notifications.position.startsWith("bottom-")
        readonly property bool atRight: !Config.notifications.position.endsWith("-left")
        // modelData is briefly null while a removed screen's window is torn down.
        readonly property real maxWidth: (modelData?.width ?? 0) - Theme.spacing.lg * 2
        readonly property real maxHeight: (modelData?.height ?? 0) - Theme.spacing.lg * 2

        name: "notifications"
        screen: modelData
        visible: modelData === Niri.focusedScreen && (hasPopups || keepVisibleForExit) && !Lock.locked
        onHasPopupsChanged: {
            if (hasPopups) {
                keepVisibleForExit = false;
                exitTimer.stop();
            } else {
                keepVisibleForExit = true;
                exitTimer.restart();
            }
        }
        onVisibleChanged: {
            if (!visible)
                wantsKeyboard = false;
        }

        anchors.top: atTop
        anchors.bottom: !atTop
        anchors.left: !atRight
        anchors.right: atRight
        margins.top: Theme.spacing.lg
        margins.bottom: Theme.spacing.lg
        margins.left: Theme.spacing.lg
        margins.right: Theme.spacing.lg
        implicitWidth: Math.max(1, Math.min(maxWidth, Config.notifications.popupWidth))
        implicitHeight: Math.max(1, Math.min(maxHeight,
            cards.contentHeight > 0 ? cards.contentHeight : keepVisibleForExit ? lastPopupHeight : 1))
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: wantsKeyboard ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        Timer {
            id: exitTimer

            interval: Math.max(1, Theme.anim.normal)
            onTriggered: win.keepVisibleForExit = false
        }

        Connections {
            target: cards

            function onContentHeightChanged(): void {
                if (cards.contentHeight > 0)
                    win.lastPopupHeight = Math.min(win.maxHeight, cards.contentHeight);
            }
        }

        NoticeList {
            id: cards

            anchors.fill: parent
            // Cards slide towards the screen edge they sit on.
            edgeSide: win.atRight ? 1 : -1
            verticalLayoutDirection: win.atTop ? ListView.TopToBottom : ListView.BottomToTop

            model: ScriptModel {
                values: win.visible ? Notifs.popups : []
            }

            delegate: NoticeCard {
                required property var modelData

                notice: modelData
                width: cards.width
                showActions: true
                compact: true
                popupCard: true
                slidingOut: modelData.dismissing
                slideDirection: win.atRight ? 1 : -1
                onReplyRequested: win.wantsKeyboard = true
                onReplyFinished: win.wantsKeyboard = false
            }
        }
    }
}
