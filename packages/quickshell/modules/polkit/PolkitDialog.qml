pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Polkit
import Quickshell.Wayland
import qs.components
import qs.services
import qs.theme

Scope {
    id: root

    property ShellScreen output: null
    readonly property AuthFlow flow: agent.flow
    readonly property bool activeRequest: agent.isActive && agent.flow !== null

    PolkitAgent {
        id: agent

        onAuthenticationRequestStarted: {
            if (Lock.locked) {
                Qt.callLater(() => agent.flow?.cancelAuthenticationRequest());
                return;
            }
            Panels.close();
            root.output = Niri.focusedScreen;
        }
    }

    Connections {
        target: Lock
        function onLockedChanged(): void {
            if (Lock.locked)
                root.flow?.cancelAuthenticationRequest();
        }
    }

    Variants {
        model: Quickshell.screens

        StyledWindow {
            id: win

            required property ShellScreen modelData

            name: "polkit"
            screen: modelData
            visible: root.activeRequest && !Lock.locked
                && modelData === (Quickshell.screens.includes(root.output) ? root.output : Niri.focusedScreen)
            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            // Scrim and dialog fade in together; the dialog also settles up
            // from a slightly smaller size.
            StyledRect {
                anchors.fill: parent
                color: Theme.alpha(Theme.color.scrim, Theme.scrimOpacity)
                opacity: win.visible ? 1 : 0

                Behavior on opacity {
                    Anim {}
                }
            }

            Shortcut {
                sequence: "Escape"
                enabled: win.visible
                onActivated: root.flow?.cancelAuthenticationRequest()
            }

            Elevation {
                target: dialog
                level: Theme.elevation.panel
            }

            StyledRect {
                id: dialog

                anchors.centerIn: parent
                width: Math.min(parent.width - Theme.spacing.xl * 2, 440)
                implicitHeight: form.implicitHeight + Theme.spacing.xl * 2
                color: Theme.color.surface
                radius: Theme.radius.xl
                border.width: Theme.border.width
                border.color: Theme.border.color
                opacity: win.visible ? 1 : 0
                scale: win.visible ? 1 : 0.95

                Behavior on opacity {
                    Anim {
                        curve: Theme.anim.curves.emphasizedDecel
                    }
                }

                Behavior on scale {
                    Anim {
                        duration: Theme.anim.slow
                        curve: Theme.anim.curves.emphasizedDecel
                    }
                }

                ColumnLayout {
                    id: form

                    anchors.fill: parent
                    anchors.margins: Theme.spacing.xl
                    spacing: Theme.spacing.md

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacing.md

                        Icon {
                            name: "lock_outline"
                            size: Theme.size.icon * 1.5
                            color: Theme.color.accent
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: qsTr("Authentication required")
                            font.pixelSize: Theme.font.lg
                            font.weight: Font.DemiBold
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: root.flow?.message ?? ""
                        color: Theme.color.textMuted
                        wrapMode: Text.Wrap
                    }

                    TextField {
                        id: response

                        Layout.fillWidth: true
                        placeholder: root.flow?.inputPrompt || qsTr("Password")
                        password: !(root.flow?.responseVisible ?? false)
                        enabled: win.visible && (root.flow?.isResponseRequired ?? false)
                        sensitive: true
                        onEnabledChanged: {
                            text = "";
                            if (enabled)
                                input.forceActiveFocus();
                        }
                        onAccepted: {
                            if (enabled) {
                                const value = text;
                                text = "";
                                root.flow?.submit(value);
                            }
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: root.flow?.supplementaryMessage ?? ""
                        color: root.flow?.supplementaryIsError ? Theme.color.danger : Theme.color.textMuted
                        visible: text !== ""
                        wrapMode: Text.Wrap
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        spacing: Theme.spacing.sm

                        TextButton {
                            text: qsTr("Cancel")
                            color: Theme.color.cardHigh
                            Accessible.name: qsTr("Cancel")
                            onClicked: root.flow?.cancelAuthenticationRequest()
                        }

                        TextButton {
                            text: qsTr("Authenticate")
                            color: Theme.color.primary
                            textColor: Theme.color.primaryText
                            tint: Theme.color.primaryText
                            disabled: !response.enabled
                            opacity: disabled ? Theme.disabledOpacity : 1
                            Accessible.name: qsTr("Authenticate")
                            onClicked: response.accepted()
                        }
                    }
                }
            }
        }
    }
}
