pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.theme
import qs.components
import qs.services

// One surface follows the focused output. Each event selects the controls
// that belong to that device and extends the same hide deadline.
StyledWindow {
    id: root

    name: "osd"
    implicitWidth: Math.min((Niri.focusedScreen?.width ?? 400) - Theme.spacing.xl * 2, kind === "media" ? 420 : 300)
    implicitHeight: content.implicitHeight
    // Stay mapped while the hide animation plays.
    visible: (showing || content.opacity > 0) && !Lock.locked && Niri.focusedScreen !== null
    anchors.top: kind === "media"
    anchors.bottom: kind !== "media"
    margins.top: kind === "media" ? Theme.size.pill + Theme.spacing.lg : 0
    margins.bottom: kind !== "media" ? Theme.size.pill + Theme.spacing.lg : 0
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    screen: Niri.focusedScreen

    property string kind: ""
    property bool showing: false

    function show(device: string): void {
        if (!Lock.locked) {
            kind = device;
            showing = true;
            hideTimer.restart();
        }
    }

    Connections {
        target: Lock
        function onLockedChanged(): void {
            if (Lock.locked)
                root.showing = false;
        }
    }

    Timer {
        id: hideTimer
        interval: Math.max(1, Config.osd.timeout)
        onTriggered: {
            if (hover.hovered)
                restart();
            else
                root.showing = false;
        }
    }

    Connections {
        target: Audio
        function onChanged(): void { root.show("audio"); }
    }
    Connections {
        target: Brightness
        function onChanged(): void { root.show("brightness"); }
    }
    Connections {
        target: Media
        function onChanged(): void {
            if (Media.available)
                root.show("media");
        }
    }

    StyledRect {
        id: content

        anchors.fill: parent
        implicitHeight: Math.max(level.implicitHeight, transport.implicitHeight) + Theme.spacing.md * 2
        radius: Theme.radius.xl
        color: Theme.color.surface
        border.width: Theme.border.width
        border.color: Theme.border.color
        opacity: root.showing ? 1 : 0
        scale: root.showing ? 1 : 0.95
        transformOrigin: root.kind === "media" ? Item.Top : Item.Bottom

        Behavior on opacity {
            Anim {
                duration: root.showing ? Theme.anim.normal : Theme.anim.fast
                curve: root.showing ? Theme.anim.curves.emphasizedDecel : Theme.anim.curves.standardAccel
            }
        }

        Behavior on scale {
            Anim {
                duration: root.showing ? Theme.anim.normal : Theme.anim.fast
                curve: root.showing ? Theme.anim.curves.emphasizedDecel : Theme.anim.curves.standardAccel
            }
        }

        HoverHandler { id: hover }

        RowLayout {
            id: level

            readonly property bool audio: root.kind === "audio"

            anchors.fill: parent
            anchors.margins: Theme.spacing.md
            visible: root.kind !== "media"
            spacing: Theme.spacing.sm

            IconButton {
                icon: level.audio ? (Audio.muted ? "volume_mute" : "volume_high") : "brightness_6"
                active: level.audio && Audio.muted
                disabled: !level.audio || !Audio.available
                Accessible.name: level.audio ? qsTr("Mute") : qsTr("Brightness")
                onClicked: Audio.toggleMute()
            }

            Slider {
                Layout.fillWidth: true
                value: level.audio ? Audio.volume : Brightness.percent / 100
                disabled: level.audio ? !Audio.available : !Brightness.available
                onMoved: value => {
                    if (level.audio)
                        Audio.setVolume(value);
                    else
                        Brightness.setPercent(value * 100);
                }
            }

            StyledText {
                Layout.preferredWidth: Theme.size.icon * 2
                horizontalAlignment: Text.AlignRight
                text: Math.round((level.audio ? Audio.volume : Brightness.percent / 100) * 100) + "%"
                color: Theme.color.textMuted
            }
        }

        RowLayout {
            id: transport

            anchors.fill: parent
            anchors.margins: Theme.spacing.md
            visible: root.kind === "media"
            spacing: Theme.spacing.xs

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.xs

                StyledText {
                    Layout.fillWidth: true
                    text: Media.title || Media.player?.identity || ""
                    font.bold: true
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: Media.artist
                    visible: text !== ""
                    color: Theme.color.textMuted
                    font.pixelSize: Theme.font.sm
                    elide: Text.ElideRight
                }
            }

            IconButton {
                icon: "skip_previous"
                disabled: !Media.player?.canGoPrevious
                Accessible.name: qsTr("Previous track")
                onClicked: Media.previous()
            }

            IconButton {
                icon: Media.playing ? "pause" : "play"
                disabled: !Media.player?.canTogglePlaying
                Accessible.name: qsTr("Play or pause")
                onClicked: Media.toggle()
            }

            IconButton {
                icon: "skip_next"
                disabled: !Media.player?.canGoNext
                Accessible.name: qsTr("Next track")
                onClicked: Media.next()
            }
        }
    }
}
