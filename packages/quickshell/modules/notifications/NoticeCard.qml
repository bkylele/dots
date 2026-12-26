pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import qs.components
import qs.config
import qs.services
import qs.theme

StyledRect {
    id: root

    required property var notice
    property bool showActions: false
    property bool compact: false
    property bool popupCard: false
    // Inside an app group: the group header names the app, so the card drops
    // its own app row and shows the time beside the summary instead.
    property bool grouped: false
    property bool slidingOut: false
    property int slideDirection: 1
    readonly property var notification: notice?.notification ?? null
    readonly property bool replying: reply.input.activeFocus || reply.text !== ""
    readonly property string timeText: notice?.time ? Qt.formatTime(new Date(notice.time), Qt.locale().timeFormat(Locale.ShortFormat)) : ""

    // notification.image is either a real picture (image:// or a file) or just
    // an icon name; only pictures get the large preview.
    readonly property string imageHint: notification?.image ?? ""
    readonly property bool imageIsPicture: imageHint.startsWith("image://") || imageHint.startsWith("file://") || imageHint.startsWith("/")
    readonly property string previewSource: imageIsPicture && imageHint !== notice?.appIcon ? imageHint : ""
    readonly property string iconName: notice?.appIcon || (imageIsPicture ? "" : imageHint)
    readonly property bool markup: Config.notifications.bodyMarkup
    readonly property string bodyImage: notice?.parsedBody?.image ?? ""
    property bool sent: false

    signal replyRequested
    signal replyFinished

    function cancelReply(): void {
        reply.text = "";
        reply.input.focus = false;
        root.replyFinished();
    }

    function sendReply(): void {
        if (!reply.text.trim() || !root.notification)
            return;
        root.notification.sendInlineReply(reply.text);
        reply.text = "";
        reply.input.focus = false;
        root.sent = true;
        sentTimer.restart();
        root.replyFinished();
    }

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

    Timer {
        id: sentTimer

        interval: 1500
        onTriggered: root.sent = false
    }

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
        value: hover.hovered || root.replying || root.sent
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
            visible: !root.grouped

            Image {
                Layout.preferredWidth: Theme.size.icon
                Layout.preferredHeight: Theme.size.icon
                visible: status === Image.Ready
                sourceSize.width: Theme.size.icon * 2
                sourceSize.height: Theme.size.icon * 2
                fillMode: Image.PreserveAspectFit
                source: root.iconName.startsWith("image://") || root.iconName.startsWith("file://") || root.iconName.startsWith("/")
                    ? root.iconName : root.iconName ? Quickshell.iconPath(root.iconName, true) : ""
            }

            StyledText {
                Layout.fillWidth: true
                text: root.notice?.appName || qsTr("Notification")
                color: Theme.color.textMuted
                font.pixelSize: root.compact ? Theme.font.sm : Theme.font.md
                elide: Text.ElideRight
            }

            // Older popups from the same app folded into this one.
            StyledRect {
                visible: (root.notice?.stacked ?? 0) > 0
                implicitWidth: stackLabel.implicitWidth + Theme.spacing.sm * 2
                implicitHeight: stackLabel.implicitHeight + Theme.spacing.xs
                radius: height / 2
                color: Theme.color.cardHigh

                StyledText {
                    id: stackLabel

                    anchors.centerIn: parent
                    text: "+" + (root.notice?.stacked ?? 0)
                    color: Theme.color.textMuted
                    font.pixelSize: Theme.font.sm
                    font.weight: Font.DemiBold
                }
            }

            StyledText {
                text: root.timeText
                color: Theme.color.textDim
                font.pixelSize: root.compact ? Theme.font.sm : Theme.font.md
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.md

            // Large preview for real images (photos, album art, avatars).
            RoundedImage {
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: Theme.size.icon * 2.5
                Layout.preferredHeight: Theme.size.icon * 2.5
                visible: ready
                radius: Theme.radius.md
                maxSourceSize: Theme.size.icon * 5
                source: root.previewSource
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: Theme.spacing.xs

                RowLayout {
                    Layout.fillWidth: true

                    StyledText {
                        Layout.fillWidth: true
                        text: root.notice?.summary ?? ""
                        font.weight: Font.DemiBold
                        maximumLineCount: root.compact ? 2 : 3
                        wrapMode: Text.Wrap
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignTop
                        visible: root.grouped
                        text: root.timeText
                        color: Theme.color.textDim
                        font.pixelSize: Theme.font.sm
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    // Sanitized by Notifs.parseBody: only b/i/u/br survive.
                    textFormat: root.markup ? Text.StyledText : Text.PlainText
                    text: root.markup ? (root.notice?.parsedBody?.text ?? "") : (root.notice?.body ?? "")
                    color: Theme.color.textMuted
                    font.pixelSize: root.compact ? Theme.font.sm : Theme.font.md
                    maximumLineCount: root.compact ? 4 : 5
                    wrapMode: Text.Wrap
                    elide: Text.ElideRight
                }
            }
        }

        // An image the body references (local files only).
        RoundedImage {
            Layout.fillWidth: true
            Layout.preferredHeight: ready ? Math.min(Theme.size.icon * 6, width / aspect) : 0
            visible: ready
            radius: Theme.radius.md
            maxSourceSize: 800
            source: root.bodyImage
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

        // Inline reply: Enter or the send button sends, Escape cancels. After
        // sending, the row fades to a short confirmation.
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.size.button
            visible: root.showActions && ((root.notification?.hasInlineReply ?? false) || root.sent)

            RowLayout {
                anchors.fill: parent
                spacing: Theme.spacing.sm
                opacity: root.sent ? 0 : 1
                enabled: !root.sent

                Behavior on opacity {
                    Anim {
                        duration: Theme.anim.fast
                    }
                }

                TextField {
                    id: reply

                    Layout.fillWidth: true
                    placeholder: root.notification?.inlineReplyPlaceholder || qsTr("Reply")
                    onAccepted: root.sendReply()
                    onKeyPressed: event => {
                        if (event.key === Qt.Key_Escape) {
                            event.accepted = true;
                            root.cancelReply();
                        }
                    }

                    // Release the popup's keyboard grab once the field is
                    // left empty and unfocused.
                    Connections {
                        target: reply.input

                        function onActiveFocusChanged(): void {
                            if (!reply.input.activeFocus && reply.text === "")
                                root.replyFinished();
                        }
                    }

                    TapHandler {
                        onTapped: {
                            root.replyRequested();
                            reply.input.forceActiveFocus();
                        }
                    }
                }

                IconButton {
                    icon: "send"
                    active: reply.text.trim() !== ""
                    disabled: reply.text.trim() === ""
                    Accessible.name: qsTr("Send reply")
                    onClicked: root.sendReply()
                }
            }

            RowLayout {
                anchors.centerIn: parent
                spacing: Theme.spacing.sm
                opacity: root.sent ? 1 : 0
                visible: opacity > 0

                Behavior on opacity {
                    Anim {
                        duration: Theme.anim.fast
                    }
                }

                Icon {
                    name: "check_circle_outline"
                    color: Theme.color.success
                }

                StyledText {
                    text: qsTr("Reply sent")
                    color: Theme.color.textMuted
                }
            }
        }
    }
}
