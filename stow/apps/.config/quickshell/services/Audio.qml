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

    signal changed

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    Connections {
        target: root.sink?.audio ?? null

        function onVolumeChanged(): void { root.changed(); }
        function onMutedChanged(): void { root.changed(); }
    }

    function setVolume(value: real): string {
        if (!available)
            return "audio sink unavailable";
        if (Exec.dryRun) {
            changed();
            return "volume change skipped (dry run)";
        }
        sink.audio.volume = Math.max(0, Math.min(1, value));
        changed();
        return `volume ${Math.round(sink.audio.volume * 100)}%`;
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
        if (!available)
            return "audio sink unavailable";
        if (Exec.dryRun) {
            changed();
            return "mute change skipped (dry run)";
        }
        sink.audio.muted = value;
        changed();
        return value ? "muted" : "unmuted";
    }

    IpcHandler {
        target: "audio"

        function up(): string { return root.up(); }
        function down(): string { return root.down(); }
        function toggleMute(): string { return root.toggleMute(); }
        function mute(): string { return root.setMuted(true); }
        function unmute(): string { return root.setMuted(false); }
    }
}
