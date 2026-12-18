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

    // Runs `act` on the player if it supports `what`; returns what happened,
    // for IPC.
    function control(supported: bool, what: string, act: var): string {
        if (!supported)
            return `${what} unavailable`;
        if (!Exec.allowed(what))
            return "playback change skipped (dry run)";
        const result = act(player);
        changed();
        return result;
    }

    function toggle(): string {
        return control(player?.canTogglePlaying ?? false, "playback toggle", p => {
            p.togglePlaying();
            return p.isPlaying ? "playing" : "paused";
        });
    }

    function stop(): string {
        return control(player?.canControl ?? false, "stop", p => {
            p.stop();
            return "stopped";
        });
    }

    function next(): string {
        return control(player?.canGoNext ?? false, "next track", p => {
            p.next();
            return "next track";
        });
    }

    function previous(): string {
        return control(player?.canGoPrevious ?? false, "previous track", p => {
            p.previous();
            return "previous track";
        });
    }

    IpcHandler {
        target: "media"

        function toggle(): string { return root.toggle(); }
        function stop(): string { return root.stop(); }
        function next(): string { return root.next(); }
        function previous(): string { return root.previous(); }
    }
}
