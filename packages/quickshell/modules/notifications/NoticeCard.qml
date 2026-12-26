pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import qs.components
import qs.services
import qs.theme

StyledRect {
    id: root

    required property var notice
    property bool showActions: false
    property bool compact: false
    property bool popupCard: false
    property bool slidingOut: false
    property int slideDirection: 1
    readonly property var notification: notice?.notification ?? null
    readonly property bool replying: reply.input.activeFocus || reply.text !== ""

    signal replyRequested
    signal replyFinished

    implicitHeight: content.implicitHeight + (compact ? Theme.spacing.sm : Theme.spacing.md) * 2
    readonly property bool critical: notice?.urgency === NotificationUrgency.Critical

    // Popups float on the surface tone; history cards sit in the panel.
    color: popupCard ? Theme.color.surface : Theme.color.card
    radius: Theme.radius.lg
    border.width: Theme.border.width
    border.color: critical ? Theme.alpha(Theme.color.danger, 0.6) : Theme.color.border

    Translate {
        id: slideTransform

        x: root.slidingOut ? root.width * root.slideDirection : 0
        Behavior on x {
            Anim {
                duration: Theme.anim.fast
                curve: Theme.anim.curves.standardAccel
            }
        }
    }

    transform: slideTransform

    HoverHandler {
        id: hover
    }

    // Text and empty space dismiss the popup. Child action buttons and the
    // inline reply field remain above this area and keep their own input.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        onClicked: {
            if (root.popupCard)
                Notifs.dismissPopup(root.notice);
            else
                Notifs.removeAnimated(root.notice);
        }
    }

    Binding {
        target: root.notice
        property: "interacting"
        value: hover.hovered || root.replying
        when: root.showActions && root.notice != null
    }

    // Critical notifications get a danger accent bar on the leading edge.
    Rectangle {
        anchors.left: parent.left
        anchors.leftMargin: Theme.spacing.xs
        anchors.verticalCenter: parent.verticalCenter
        width: 3
        height: parent.height - root.radius * 2
        radius: width / 2
        color: Theme.color.danger
        opacity: root.critical ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            Anim {
                duration: Theme.anim.fast
            }
        }
    }

    ColumnLayout {
        id: content

        anchors.fill: parent
        anchors.margins: root.compact ? Theme.spacing.sm : Theme.spacing.md
        spacing: Theme.spacing.xs

        RowLayout {
            Layout.fillWidth: true

            Image {
                readonly property string icon: root.notification?.image || root.notice?.appIcon || ""

                Layout.preferredWidth: Theme.size.icon
                Layout.preferredHeight: Theme.size.icon
                visible: status === Image.Ready
                sourceSize.width: Theme.size.icon * 2
                sourceSize.height: Theme.size.icon * 2
                fillMode: Image.PreserveAspectFit
                source: icon.startsWith("image://") || icon.startsWith("file://") || icon.startsWith("/")
                    ? icon : icon ? Quickshell.iconPath(icon, true) : ""
            }

            StyledText {
                Layout.fillWidth: true
                text: root.notice?.appName || qsTr("Notification")
                color: Theme.color.textMuted
                font.pixelSize: root.compact ? Theme.font.sm : Theme.font.md
                elide: Text.ElideRight
            }

            StyledText {
                text: root.notice?.time ? Qt.formatTime(new Date(root.notice.time), Qt.locale().timeFormat(Locale.ShortFormat)) : ""
                color: Theme.color.textDim
                font.pixelSize: root.compact ? Theme.font.sm : Theme.font.md
            }
        }

        StyledText {
            Layout.fillWidth: true
            text: root.notice?.summary ?? ""
            font.weight: Font.DemiBold
            maximumLineCount: root.compact ? 2 : 3
            wrapMode: Text.Wrap
            elide: Text.ElideRight
        }

        StyledText {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.notice?.body ?? ""
            color: Theme.color.textMuted
            font.pixelSize: root.compact ? Theme.font.sm : Theme.font.md
            maximumLineCount: root.compact ? 4 : 5
            wrapMode: Text.Wrap
            elide: Text.ElideRight
        }

        Flow {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm
            visible: root.showActions && !!root.notification

            Repeater {
                model: root.notification?.actions ?? []

                TextButton {
                    required property var modelData

                    text: modelData.text || qsTr("Open")
                    color: Theme.color.cardHigh
                    textColor: Theme.color.text
                    font.pixelSize: Theme.font.sm
                    font.weight: Font.DemiBold
                    onClicked: modelData.invoke()
                }
            }
        }

        TextField {
            id: reply

            Layout.fillWidth: true
            visible: root.showActions && (root.notification?.hasInlineReply ?? false)
            placeholder: root.notification?.inlineReplyPlaceholder || qsTr("Reply")
            onAccepted: {
                if (!text.trim() || !root.notification)
                    return;
                root.notification.sendInlineReply(text);
                text = "";
                input.focus = false;
                root.replyFinished();
            }

            TapHandler {
                onTapped: {
                    root.replyRequested();
                    reply.input.forceActiveFocus();
                }
            }
        }
    }
}
