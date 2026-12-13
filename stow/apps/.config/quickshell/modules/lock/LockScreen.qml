pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Wayland
import qs.components
import qs.services
import qs.theme

WlSessionLock {
    id: lockWindow

    locked: Lock.locked
    onSecureChanged: Lock.secure = secure

    readonly property Timer lockDeadline: Timer {
        interval: 4500
        running: Lock.locked && !Lock.secure
        onTriggered: {
            if (!lockWindow.locked) {
                Lock.locked = false;
                Notifs.send(qsTr("Session lock unavailable"), qsTr("The compositor refused the lock request."), "critical", "");
            }
        }
    }

    WlSessionLockSurface {
        // The compositor must never show desktop pixels through the lock.
        color: Theme.alpha(Theme.color.background, 1)

        Item {
            anchors.fill: parent

            ColumnLayout {
                anchors.centerIn: parent
                width: Math.min(parent.width - Theme.spacing.xl * 2, 320)
                spacing: Theme.spacing.lg

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Time.format(Time.timeFormat)
                    font.pixelSize: Theme.font.display
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Time.format("dddd, MMMM d")
                    color: Theme.color.textMuted
                }

                TextField {
                    id: password

                    Layout.fillWidth: true
                    placeholder: Lock.prompt
                    password: !Lock.responseVisible
                    enabled: Lock.secure && !Lock.waiting
                    input.inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                    onEnabledChanged: {
                        if (enabled)
                            input.forceActiveFocus();
                    }
                    onAccepted: {
                        const response = text;
                        text = "";
                        Lock.submit(response);
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    color: Theme.color.danger
                    text: Lock.waiting ? qsTr("Authenticating…") : Lock.message
                    wrapMode: Text.Wrap
                }
            }
        }
    }
}
