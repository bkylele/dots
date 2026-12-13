pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// MPRIS transport controls and the currently active player.
Singleton {
    id: root

    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.isPlaying) ?? players[0] ?? null
    readonly property bool available: !!player
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property bool playing: player?.isPlaying ?? false

    signal changed

    Connections {
        target: root.player

        function onTrackTitleChanged(): void { root.changed(); }
        function onTrackArtistChanged(): void { root.changed(); }
        function onPlaybackStateChanged(): void { root.changed(); }
    }

    function toggle(): string {
        if (!player?.canTogglePlaying)
            return "playback toggle unavailable";
        if (Exec.dryRun)
            return "playback change skipped (dry run)";
        player.togglePlaying();
        changed();
        return player.isPlaying ? "playing" : "paused";
    }

    function stop(): string {
        if (!player?.canControl)
            return "stop unavailable";
        if (Exec.dryRun)
            return "playback change skipped (dry run)";
        player.stop();
        changed();
        return "stopped";
    }

    function next(): string {
        if (!player?.canGoNext)
            return "next track unavailable";
        if (Exec.dryRun)
            return "playback change skipped (dry run)";
        player.next();
        changed();
        return "next track";
    }

    function previous(): string {
        if (!player?.canGoPrevious)
            return "previous track unavailable";
        if (Exec.dryRun)
            return "playback change skipped (dry run)";
        player.previous();
        changed();
        return "previous track";
    }

    IpcHandler {
        target: "media"

        function toggle(): string { return root.toggle(); }
        function stop(): string { return root.stop(); }
        function next(): string { return root.next(); }
        function previous(): string { return root.previous(); }
    }
}
