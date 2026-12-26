pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.theme
import qs.components
import qs.services
import qs.modules.dashboard

// Second tab: the active MPRIS player. Art, track text, a seek bar, transport
// and shuffle/loop controls, a player selector when several players run, the
// player's own volume and a shortcut to the volume mixer. The active player
// logic lives in the Media service.
DashboardTab {
    id: root
    title: qsTr("media")

    readonly property real artSize: compact ? 88 : Math.min(132, height * 0.3)
    readonly property real gap: compact ? Theme.spacing.sm : Theme.spacing.md

    Ref {
        service: Media
        active: root.visible
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: root.gap

        Item {
            id: stage

            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                id: main

                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                spacing: root.gap
                opacity: Media.available ? 1 : 0
                visible: opacity > 0

                Behavior on opacity {
                    Anim {
                        duration: Theme.anim.normal
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: root.gap

                    AlbumArt {
                        Layout.preferredWidth: root.artSize
                        Layout.preferredHeight: root.artSize
                        source: Media.artUrl
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Theme.spacing.xs

                        StyledText {
                            Layout.fillWidth: true
                            font.pixelSize: root.compact ? Theme.font.md : Theme.font.lg
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                            text: Media.title || Media.player?.identity || ""
                        }

                        StyledText {
                            Layout.fillWidth: true
                            color: Theme.color.textMuted
                            elide: Text.ElideRight
                            visible: text !== ""
                            text: Media.artist
                        }

                        StyledText {
                            Layout.fillWidth: true
                            font.pixelSize: Theme.font.sm
                            color: Theme.color.textDim
                            elide: Text.ElideRight
                            visible: text !== ""
                            text: Media.album
                        }

                        // Player selector, only when more than one player runs.
                        Flickable {
                            id: chips

                            Layout.fillWidth: true
                            Layout.topMargin: Theme.spacing.xs
                            implicitHeight: 32
                            visible: Media.players.length > 1
                            contentWidth: chipRow.implicitWidth
                            contentHeight: height
                            clip: true
                            interactive: contentWidth > width
                            boundsBehavior: Flickable.StopAtBounds

                            Row {
                                id: chipRow

                                spacing: Theme.spacing.xs

                                Repeater {
                                    model: Media.playerModel

                                    ButtonBase {
                                        id: chip

                                        required property var modelData
                                        readonly property bool current: modelData === Media.player

                                        width: Math.min(chipText.implicitWidth + Theme.spacing.md * 2, chips.width)
                                        height: chips.height
                                        radius: height / 2
                                        color: current ? Theme.color.primaryContainer : Theme.color.cardHigh
                                        tint: current ? Theme.color.primaryContainerText : Theme.color.text
                                        Accessible.name: modelData.identity
                                        onClicked: Media.select(modelData)

                                        StyledText {
                                            id: chipText

                                            anchors.fill: parent
                                            anchors.leftMargin: Theme.spacing.md
                                            anchors.rightMargin: Theme.spacing.md
                                            horizontalAlignment: Text.AlignHCenter
                                            font.pixelSize: Theme.font.sm
                                            elide: Text.ElideRight
                                            color: chip.current ? Theme.color.primaryContainerText : Theme.color.textMuted
                                            text: chip.modelData.identity
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                PlayerSeekBar {
                    Layout.fillWidth: true
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: root.compact ? Theme.spacing.xs : Theme.spacing.sm

                    IconButton {
                        icon: "shuffle"
                        active: Media.shuffle
                        activeColor: Theme.color.primaryContainer
                        activeTextColor: Theme.color.primaryContainerText
                        disabled: !Media.canShuffle
                        idleColor: Theme.color.card
                        Accessible.name: qsTr("Shuffle")
                        onClicked: Media.toggleShuffle()
                    }

                    IconButton {
                        icon: "skip_previous"
                        iconSize: Theme.size.icon + 4
                        disabled: !Media.player?.canGoPrevious
                        Accessible.name: qsTr("Previous track")
                        onClicked: Media.previous()
                    }

                    IconButton {
                        implicitWidth: 56
                        implicitHeight: 56
                        icon: Media.playing ? "pause" : "play"
                        iconSize: 28
                        fadeIconOnChange: true
                        active: true
                        disabled: !Media.player?.canTogglePlaying
                        disabledColor: Theme.color.disabled
                        Accessible.name: Media.playing ? qsTr("Pause") : qsTr("Play")
                        onClicked: Media.toggle()
                    }

                    IconButton {
                        icon: "skip_next"
                        iconSize: Theme.size.icon + 4
                        disabled: !Media.player?.canGoNext
                        Accessible.name: qsTr("Next track")
                        onClicked: Media.next()
                    }

                    IconButton {
                        icon: Media.loop === MprisLoopState.Track ? "repeat_once" : "repeat"
                        fadeIconOnChange: true
                        active: Media.loop !== MprisLoopState.None
                        activeColor: Theme.color.primaryContainer
                        activeTextColor: Theme.color.primaryContainerText
                        disabled: !Media.canLoop
                        idleColor: Theme.color.card
                        Accessible.name: qsTr("Repeat")
                        onClicked: Media.cycleLoop()
                    }
                }

                // The player's own volume and the way into the mixer, inset
                // so the row stays well inside the circle.
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: main.width * 0.8
                    spacing: Theme.spacing.sm

                    Icon {
                        Layout.preferredWidth: Theme.size.icon + 2
                        name: Media.volume <= 0 ? "volume_mute" : Media.volume < 0.34 ? "volume_low" : Media.volume < 0.67 ? "volume_medium" : "volume_high"
                        color: Theme.color.textMuted
                        opacity: Media.canVolume ? 1 : 0.4
                    }

                    Slider {
                        Layout.fillWidth: true
                        disabled: !Media.canVolume
                        value: Media.volume
                        onMoved: v => Media.setVolume(v)
                    }

                    MixerButton {}
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Theme.spacing.sm
                opacity: Media.available ? 0 : 1
                visible: opacity > 0

                Behavior on opacity {
                    Anim {
                        duration: Theme.anim.normal
                    }
                }

                Icon {
                    Layout.alignment: Qt.AlignHCenter
                    name: "music_off"
                    size: 48
                    color: Theme.color.textDim
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    color: Theme.color.textDim
                    text: qsTr("Nothing playing")
                }

                MixerButton {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: Theme.spacing.sm
                }
            }
        }

    }

    component MixerButton: IconButton {
        icon: "tune_vertical"
        idleColor: Theme.color.card
        Accessible.name: qsTr("Volume mixer")
        onClicked: Dashboard.setDetail("mixer")
    }
}
