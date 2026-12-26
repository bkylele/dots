pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// MPRIS transport controls and the currently active player. The active player
// is the one the user picked with select() for as long as it exists, otherwise
// the first one that is playing, otherwise the first one. The playback
// position is polled only while a view holds a reference
// (`Ref { service: Media }`).
Singleton {
    id: root

    // Views that show the playback position: refs++ / refs-- (use Ref).
    property int refs: 0

    readonly property var players: Mpris.players.values
    // The model itself, stable for Repeaters (delegates get `modelData`).
    readonly property var playerModel: Mpris.players
    // Picked with select(); null follows the playing player.
    property var selected: null
    readonly property var player: (selected && players.includes(selected) ? selected : null)
        ?? players.find(p => p.isPlaying) ?? players[0] ?? null
    readonly property bool available: !!player
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string album: player?.trackAlbum ?? ""
    readonly property string artUrl: player?.trackArtUrl ?? ""
    readonly property bool playing: player?.isPlaying ?? false
    // Seconds. Re-read whenever the player (or the poll below) reports it.
    readonly property real position: player?.positionSupported ? Math.max(0, player.position) : 0
    readonly property real length: player?.lengthSupported ? Math.max(0, player.length) : 0
    readonly property bool canSeek: (player?.canSeek ?? false) && (player?.positionSupported ?? false) && length > 0
    readonly property bool shuffle: player?.shuffle ?? false
    readonly property bool canShuffle: player?.shuffleSupported ?? false
    readonly property int loop: player?.loopState ?? MprisLoopState.None
    readonly property bool canLoop: player?.loopSupported ?? false
    // 0..1.
    readonly property real volume: player?.volume ?? 0
    readonly property bool canVolume: player?.volumeSupported ?? false

    signal changed

    Connections {
        target: root.player

        function onTrackTitleChanged(): void { root.changed(); }
        function onTrackArtistChanged(): void { root.changed(); }
        function onPlaybackStateChanged(): void { root.changed(); }
    }

    // MprisPlayer.position is not a live property: it is read from the player
    // when positionChanged() is emitted, so emit it while playing.
    Timer {
        interval: 500
        repeat: true
        running: root.refs > 0 && root.playing
        triggeredOnStart: true
        onTriggered: root.player?.positionChanged()
    }

    onPlayerChanged: player?.positionChanged()
    onRefsChanged: if (refs > 0) player?.positionChanged()

    // Makes `p` the active player (sticks while it exists); null follows the
    // playing player again.
    function select(p: var): void {
        selected = p;
    }

    // Selects the next player in the list.
    function cyclePlayer(): string {
        if (players.length < 2)
            return "no other player";
        select(players[(players.indexOf(player) + 1) % players.length]);
        return player.identity;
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

    // Seconds from the start of the track.
    function seek(seconds: real): string {
        return control(canSeek, "seek", p => {
            p.position = Math.max(0, Math.min(length, seconds));
            p.positionChanged();
            return `position ${Math.round(p.position)}s`;
        });
    }

    function setShuffle(on: bool): string {
        return control(canShuffle, "shuffle", p => {
            p.shuffle = on;
            return on ? "shuffle on" : "shuffle off";
        });
    }

    function toggleShuffle(): string {
        return setShuffle(!shuffle);
    }

    function setLoop(state: int): string {
        return control(canLoop, "loop", p => {
            p.loopState = state;
            return `loop ${MprisLoopState.toString(state).toLowerCase()}`;
        });
    }

    // None -> Playlist -> Track -> None.
    function cycleLoop(): string {
        return setLoop(loop === MprisLoopState.None ? MprisLoopState.Playlist
            : loop === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None);
    }

    // 0..1.
    function setVolume(value: real): string {
        return control(canVolume, "player volume", p => {
            p.volume = Math.max(0, Math.min(1, value));
            return `volume ${Math.round(p.volume * 100)}%`;
        });
    }

    IpcHandler {
        target: "media"

        function toggle(): string { return root.toggle(); }
        function stop(): string { return root.stop(); }
        function next(): string { return root.next(); }
        function previous(): string { return root.previous(); }
        function seek(seconds: real): string { return root.seek(seconds); }
        function shuffle(): string { return root.toggleShuffle(); }
        function loop(): string { return root.cycleLoop(); }
        function player(): string { return root.cyclePlayer(); }
    }
}
