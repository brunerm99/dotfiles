pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// The media player the bar shows: whichever is playing, or else the one that
// played last.
Singleton {
    id: root

    // A player with nothing loaded, such as a browser whose video has ended,
    // is not worth a place on the bar.
    readonly property list<MprisPlayer> players: Mpris.players.values.filter(player => player.playbackState !== MprisPlaybackState.Stopped || player.trackTitle !== "")
    readonly property MprisPlayer playing: players.find(player => player.isPlaying) ?? null
    property MprisPlayer last: null
    readonly property MprisPlayer player: playing ?? players.find(player => player === last) ?? players[0] ?? null

    onPlayingChanged: {
        if (playing)
            last = playing;
    }

    // Go to the player's window, on whichever workspace it is.
    function reveal() {
        if (!player)
            return;
        finder.wanted = player;
        finder.exec([Quickshell.shellDir + "/scripts/focus-player", player.dbusName, player.desktopEntry, player.trackTitle]);
    }

    Process {
        id: finder

        property MprisPlayer wanted: null

        // No window was found: the player may still know how to show itself.
        onExited: code => {
            if (code !== 0 && wanted?.canRaise)
                wanted.raise();
        }
    }
}
