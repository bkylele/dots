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
                width: Math.min(parent.width - Theme.spacing.xl * 2, 360)
                spacing: Theme.spacing.lg

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Time.format(Time.timeFormat)
                    font.pixelSize: Theme.font.display
                    font.weight: Font.DemiBold
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Time.format("dddd, MMMM d")
                    color: Theme.color.textMuted
                }

                Item {
                    id: boxHolder

                    Layout.fillWidth: true
                    Layout.topMargin: Theme.spacing.lg
                    implicitHeight: box.implicitHeight

                    // Wrong password: a short horizontal shake.
                    transform: Translate {
                        id: shake
                    }

                    SequentialAnimation {
                        id: shakeAnim

                        Anim {
                            target: shake
                            property: "x"
                            to: -Theme.spacing.md
                            duration: Theme.anim.fast / 3
                        }
                        Anim {
                            target: shake
                            property: "x"
                            to: Theme.spacing.md
                            duration: Theme.anim.fast / 2
                        }
                        Anim {
                            target: shake
                            property: "x"
                            to: -Theme.spacing.sm
                            duration: Theme.anim.fast / 2
                        }
                        Anim {
                            target: shake
                            property: "x"
                            to: 0
                            duration: Theme.anim.fast / 3
                        }
                    }

                    Elevation {
                        target: box
                        level: Theme.elevation.popup
                    }

                    StyledRect {
                        id: box

                        readonly property bool failed: Lock.message !== "" && !Lock.waiting

                        anchors.left: parent.left
                        anchors.right: parent.right
                        implicitHeight: password.implicitHeight + Theme.spacing.md * 2
                        radius: Theme.radius.xl
                        color: Theme.color.surface
                        border.width: Theme.border.width
                        border.color: failed ? Theme.alpha(Theme.color.danger, 0.7) : Theme.color.border

                        Behavior on border.color {
                            ColorAnim {}
                        }

                        TextField {
                            id: password

                            anchors.fill: parent
                            anchors.margins: Theme.spacing.md
                            placeholder: Lock.prompt
                            password: !Lock.responseVisible
                            enabled: Lock.secure && !Lock.waiting
                            sensitive: true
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
                    }

                    Connections {
                        target: Lock

                        function onMessageChanged(): void {
                            if (Lock.message !== "")
                                shakeAnim.restart();
                        }
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    color: Lock.waiting ? Theme.color.textMuted : Theme.color.danger
                    text: Lock.waiting ? qsTr("Authenticating…") : Lock.message
                    wrapMode: Text.Wrap
                }
            }
        }
    }
}
