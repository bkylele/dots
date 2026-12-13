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

            StyledRect {
                anchors.fill: parent
                color: Theme.alpha(Theme.color.scrim, Theme.scrimOpacity)
            }

            Shortcut {
                sequence: "Escape"
                enabled: win.visible
                onActivated: root.flow?.cancelAuthenticationRequest()
            }

            StyledRect {
                anchors.centerIn: parent
                width: Math.min(parent.width - Theme.spacing.xl * 2, 440)
                implicitHeight: form.implicitHeight + Theme.spacing.xl * 2
                color: Theme.color.background
                radius: Theme.radius.xl

                ColumnLayout {
                    id: form

                    anchors.fill: parent
                    anchors.margins: Theme.spacing.xl
                    spacing: Theme.spacing.md

                    StyledText {
                        Layout.fillWidth: true
                        text: qsTr("Authentication required")
                        font.pixelSize: Theme.font.lg
                        font.bold: true
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: root.flow?.message ?? ""
                        wrapMode: Text.Wrap
                    }

                    TextField {
                        id: response

                        Layout.fillWidth: true
                        placeholder: root.flow?.inputPrompt || qsTr("Password")
                        password: !(root.flow?.responseVisible ?? false)
                        enabled: win.visible && (root.flow?.isResponseRequired ?? false)
                        input.inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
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

                        IconButton {
                            icon: "close"
                            Accessible.name: qsTr("Cancel")
                            onClicked: root.flow?.cancelAuthenticationRequest()
                        }

                        IconButton {
                            icon: "check"
                            Accessible.name: qsTr("Authenticate")
                            disabled: !response.enabled
                            onClicked: response.accepted()
                        }
                    }
                }
            }
        }
    }
}
