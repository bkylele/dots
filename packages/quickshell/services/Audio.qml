pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.config

// Default PipeWire sink controls. The service owns the IPC surface so keybinds
// and the OSD always operate on the same node.
Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool available: !!sink?.audio
    readonly property real volume: available ? sink.audio.volume : 0
    readonly property bool muted: available ? sink.audio.muted : false

    // Mixer data. All nodes are tracked so their audio and properties bind.
    // The lists re-derive when nodes come, go or finish binding; views feed
    // them to a ScriptModel so rows are diffed, not rebuilt.
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool micAvailable: !!source?.audio
    readonly property real micVolume: micAvailable ? source.audio.volume : 0
    readonly property bool micMuted: micAvailable ? source.audio.muted : false
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && !!n.audio)
    readonly property var sources: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && !!n.audio
        && (n.type & PwNodeType.AudioSource) !== 0)
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream && !!n.audio
        && (n.type & PwNodeType.AudioOutStream) === PwNodeType.AudioOutStream)

    signal changed

    PwObjectTracker {
        objects: Pipewire.nodes.values
    }

    function nodeLabel(node: var): string {
        return node ? (node.nickname || node.description || node.name) : "";
    }

    function streamApp(node: var): string {
        const p = node?.properties ?? {};
        return p["application.name"] || p["node.description"] || node?.description || node?.name || "";
    }

    function streamMedia(node: var): string {
        const media = node?.properties?.["media.name"] ?? "";
        return media === streamApp(node) ? "" : media;
    }

    // Icon file for a stream's app, or "" when the theme has none.
    function streamIcon(node: var): string {
        const p = node?.properties ?? {};
        for (const name of [p["application.icon-name"], p["application.process.binary"], p["application.name"]]) {
            if (name) {
                const path = Quickshell.iconPath(String(name).toLowerCase(), true);
                if (path)
                    return path;
            }
        }
        return "";
    }

    function setDefaultSink(node: var): void {
        if (node && Exec.allowed("switch audio output"))
            Pipewire.preferredDefaultAudioSink = node;
    }

    function setDefaultSource(node: var): void {
        if (node && Exec.allowed("switch audio input"))
            Pipewire.preferredDefaultAudioSource = node;
    }

    function setNodeVolume(node: var, value: real): void {
        if (node?.audio && Exec.allowed("volume change"))
            node.audio.volume = Math.max(0, Math.min(1, value));
    }

    function setNodeMuted(node: var, value: bool): void {
        if (node?.audio && Exec.allowed("mute change"))
            node.audio.muted = value;
    }

    function setMicVolume(value: real): void {
        setNodeVolume(source, value);
    }

    function setMicMuted(value: bool): string {
        if (!micAvailable)
            return "audio source unavailable";
        if (!Exec.allowed("mic mute change"))
            return "mic mute skipped (dry run)";
        source.audio.muted = value;
        return value ? "mic muted" : "mic unmuted";
    }

    Connections {
        target: root.sink?.audio ?? null

        function onVolumeChanged(): void { root.changed(); }
        function onMutedChanged(): void { root.changed(); }
    }

    // Applies a change to the default sink and returns what happened, for
    // IPC. The OSD is told even in a dry run, so tests can show it.
    function change(what: string, apply: var): string {
        if (!available)
            return "audio sink unavailable";
        const result = Exec.allowed(what) ? apply(sink.audio) : `${what} skipped (dry run)`;
        changed();
        return result;
    }

    function setVolume(value: real): string {
        return change("volume change", audio => {
            audio.volume = Math.max(0, Math.min(1, value));
            return `volume ${Math.round(audio.volume * 100)}%`;
        });
    }

    function up(): string {
        return setVolume(volume + Config.osd.volumeStep / 100);
    }

    function down(): string {
        return setVolume(volume - Config.osd.volumeStep / 100);
    }

    function toggleMute(): string {
        return setMuted(!muted);
    }

    function setMuted(value: bool): string {
        return change("mute change", audio => {
            audio.muted = value;
            return value ? "muted" : "unmuted";
        });
    }

    IpcHandler {
        target: "audio"

        function up(): string { return root.up(); }
        function down(): string { return root.down(); }
        function toggleMute(): string { return root.toggleMute(); }
        function mute(): string { return root.setMuted(true); }
        function unmute(): string { return root.setMuted(false); }
        function micMute(): string { return root.setMicMuted(true); }
        function micUnmute(): string { return root.setMicMuted(false); }
        function toggleMicMute(): string { return root.setMicMuted(!root.micMuted); }

        function sinks(): string {
            return root.sinks.map(n => `${n.name}${n === root.sink ? " *" : ""}`).join("\n");
        }

        function setSink(name: string): string {
            const node = root.sinks.find(n => n.name === name);
            if (!node)
                return `no sink named ${name}`;
            root.setDefaultSink(node);
            return `sink ${name}`;
        }
    }
}
