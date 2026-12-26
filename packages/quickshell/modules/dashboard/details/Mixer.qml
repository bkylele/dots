pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.theme
import qs.components
import qs.services
import qs.modules.dashboard

// Detail page: volume mixer. One scrolling list holds every section (output
// devices + master volume, input devices + microphone, one row per playback
// stream). The model is a ScriptModel keyed by entry id, so devices and apps
// coming and going animate in place and the rest of the list keeps its rows.
DetailPage {
    id: root

    title: qsTr("Volume")

    function deviceIcon(node: var, input: bool): string {
        if (input)
            return "microphone";
        const hint = `${node?.properties?.["device.form-factor"] ?? ""} ${Audio.nodeLabel(node)}`.toLowerCase();
        return hint.includes("headphone") || hint.includes("headset") ? "headphones" : "speaker";
    }

    function levelIcon(muted: bool, value: real): string {
        return muted || value <= 0 ? "volume_mute" : value < 0.34 ? "volume_low" : value < 0.67 ? "volume_medium" : "volume_high";
    }

    // Entries: { key, kind, node, text }. Keys are stable per node.
    readonly property var entries: {
        const out = [{ key: "h-out", kind: "header", text: qsTr("Output") }];
        for (const n of Audio.sinks)
            out.push({ key: `sink:${n.id}`, kind: "sink", node: n });
        if (Audio.sinks.length === 0)
            out.push({ key: "none-out", kind: "empty", text: qsTr("No output device") });
        else
            out.push({ key: "master", kind: "master" });
        out.push({ key: "h-in", kind: "header", text: qsTr("Input") });
        for (const n of Audio.sources)
            out.push({ key: `src:${n.id}`, kind: "source", node: n });
        if (Audio.sources.length === 0)
            out.push({ key: "none-in", kind: "empty", text: qsTr("No input device") });
        else
            out.push({ key: "mic", kind: "mic" });
        out.push({ key: "h-app", kind: "header", text: qsTr("Applications") });
        for (const n of Audio.streams)
            out.push({ key: `app:${n.id}`, kind: "app", node: n });
        if (Audio.streams.length === 0)
            out.push({ key: "none-app", kind: "empty", text: qsTr("No apps playing audio") });
        return out;
    }

    content: Component {
        StyledListView {
            id: list

            spacing: Theme.spacing.xs
            model: ScriptModel {
                values: root.entries
                objectProp: "key"
            }

            add: Transition {
                Anim { property: "opacity"; from: 0; to: 1; duration: Theme.anim.normal; curve: Theme.anim.curves.emphasizedDecel }
                Anim { property: "scale"; from: 0.94; to: 1; duration: Theme.anim.normal; curve: Theme.anim.curves.expressiveFast }
            }
            remove: Transition {
                Anim { property: "opacity"; to: 0; duration: Theme.anim.fast; curve: Theme.anim.curves.standardAccel }
                Anim { property: "scale"; to: 0.94; duration: Theme.anim.fast; curve: Theme.anim.curves.standardAccel }
            }
            displaced: Transition {
                Anim { properties: "y"; duration: Theme.anim.normal; curve: Theme.anim.curves.emphasizedDecel }
            }

            delegate: Loader {
                id: slot

                required property var modelData

                width: ListView.view.width
                sourceComponent: {
                    switch (modelData.kind) {
                    case "header": return headerRow;
                    case "sink": case "source": return deviceRow;
                    case "empty": return emptyRow;
                    case "app": return appRow;
                    default: return levelRow;
                    }
                }
                onLoaded: item.entry = modelData
            }
        }
    }

    Component {
        id: headerRow

        Item {
            property var entry: null

            implicitHeight: label.implicitHeight + Theme.spacing.sm

            SectionHeader {
                id: label

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: Theme.spacing.sm
                text: parent.entry?.text ?? ""
            }
        }
    }

    Component {
        id: emptyRow

        StyledText {
            property var entry: null

            height: Theme.size.row
            text: entry?.text ?? ""
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: Theme.color.textDim
            font.pixelSize: Theme.font.sm
        }
    }

    // A selectable device: the current default is highlighted.
    Component {
        id: deviceRow

        DetailRow {
            id: dev

            property var entry: null
            readonly property bool input: entry?.kind === "source"
            readonly property var node: entry?.node ?? null

            icon: root.deviceIcon(node, input)
            title: Audio.nodeLabel(node)
            highlighted: node !== null && node === (input ? Audio.source : Audio.sink)
            checked: highlighted
            onClicked: input ? Audio.setDefaultSource(node) : Audio.setDefaultSink(node)
        }
    }

    // Master and microphone volume.
    Component {
        id: levelRow

        Card {
            id: lvl

            property var entry: null
            readonly property bool mic: entry?.kind === "mic"
            readonly property real value: mic ? Audio.micVolume : Audio.volume
            readonly property bool muted: mic ? Audio.micMuted : Audio.muted

            implicitHeight: Theme.size.row + Theme.spacing.sm

            VolumeRow {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacing.sm
                anchors.rightMargin: Theme.spacing.md
                icon: lvl.mic ? (lvl.muted ? "microphone_off" : "microphone") : root.levelIcon(lvl.muted, lvl.value)
                label: lvl.mic ? qsTr("Microphone") : qsTr("Master")
                value: lvl.value
                muted: lvl.muted
                disabled: lvl.mic ? !Audio.micAvailable : !Audio.available
                onMoved: v => lvl.mic ? Audio.setMicVolume(v) : Audio.setVolume(v)
                onToggled: lvl.mic ? Audio.setMicMuted(!lvl.muted) : Audio.toggleMute()
            }
        }
    }

    // One playback stream: app icon, name, media title, level.
    Component {
        id: appRow

        Card {
            id: app

            property var entry: null
            readonly property var node: entry?.node ?? null
            readonly property real value: node?.audio?.volume ?? 0
            readonly property bool muted: node?.audio?.muted ?? false

            implicitHeight: Theme.size.row + Theme.spacing.sm

            VolumeRow {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacing.sm
                anchors.rightMargin: Theme.spacing.md
                icon: root.levelIcon(app.muted, app.value)
                iconSource: app.node ? Audio.streamIcon(app.node) : ""
                label: Audio.streamApp(app.node)
                subtitle: Audio.streamMedia(app.node)
                value: app.value
                muted: app.muted
                muteName: qsTr("Mute %1").arg(label)
                onMoved: v => Audio.setNodeVolume(app.node, v)
                onToggled: Audio.setNodeMuted(app.node, !app.muted)
            }
        }
    }
}
