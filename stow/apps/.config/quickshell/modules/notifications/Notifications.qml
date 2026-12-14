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
        implicitWidth: Math.min(modelData.width - Theme.spacing.lg * 2, Config.notifications.popupWidth)
        implicitHeight: Math.max(1, Math.min(modelData.height - Theme.spacing.lg * 2,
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
                    win.lastPopupHeight = Math.min(modelData.height - Theme.spacing.lg * 2, cards.contentHeight);
            }
        }

        ListView {
            id: cards

            anchors.fill: parent
            spacing: Theme.spacing.sm
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            verticalLayoutDirection: win.atTop ? ListView.TopToBottom : ListView.BottomToTop

            // New cards enter from the outer edge. ListView animates displaced
            // delegates separately, so existing cards glide out of the way.
            add: Transition {
                NumberAnimation {
                    property: "x"
                    from: cards.width
                    duration: Theme.anim.normal
                    easing.type: Theme.anim.standard
                }
            }

            // The popup window is created on the first notification, so that
            // first card uses populate instead of add.
            populate: Transition {
                NumberAnimation {
                    property: "x"
                    from: cards.width
                    duration: Theme.anim.normal
                    easing.type: Theme.anim.standard
                }
            }

            addDisplaced: Transition {
                NumberAnimation {
                    property: "y"
                    duration: Theme.anim.normal
                    easing.type: Theme.anim.standard
                }
            }

            remove: Transition {
                NumberAnimation {
                    property: "x"
                    to: cards.width
                    duration: Theme.anim.normal
                    easing.type: Theme.anim.standard
                }
            }

            removeDisplaced: Transition {
                NumberAnimation {
                    property: "y"
                    duration: Theme.anim.normal
                    easing.type: Theme.anim.standard
                }
            }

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
