pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs
import qs.components
import qs.services

// The track that is playing: its spectrum, a seek bar and the transport buttons.
Column {
    id: root

    required property var ctx
    readonly property MprisPlayer player: Media.player
    readonly property real length: player?.lengthSupported ? player.length : 0
    // Where the player last said it was, in seconds, and when it said so.
    property real reported: 0
    property real reportedAt: 0
    property real now: Date.now()
    // Seconds into the track; while the seek bar is held, where it would land.
    readonly property real position: seek.held ? seek.target * length : reported + (player?.isPlaying ? (now - reportedAt) / 1000 * player.rate : 0)

    function clock(seconds) {
        const whole = Math.max(0, Math.floor(seconds));
        const hours = Math.floor(whole / 3600);
        const minutes = Math.floor(whole % 3600 / 60);
        const rest = String(whole % 60).padStart(2, "0");
        return hours > 0 ? hours + ":" + String(minutes).padStart(2, "0") + ":" + rest : minutes + ":" + rest;
    }

    width: 320
    spacing: 14

    // The position is asked for every few seconds rather than worked out from
    // what the player announces: some never announce a jump (Spotify, when it
    // resumes partway through a track), and the count then starts from nought.
    Process {
        id: ask

        command: ["busctl", "--user", "get-property", root.player?.dbusName ?? "", "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player", "Position"]

        stdout: StdioCollector {
            onStreamFinished: {
                const micros = text.match(/^x (-?\d+)/);
                if (micros === null)
                    return;
                root.reported = Number(micros[1]) / 1e6;
                root.reportedAt = root.now = Date.now();
            }
        }
    }

    Timer {
        property int beat: 0

        interval: 1000
        running: root.player !== null
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.now = Date.now();
            if (beat++ % 3 === 0)
                ask.running = true;
        }
    }

    Connections {
        target: root.player

        function onPlaybackStateChanged() {
            ask.running = true;
        }

        function onTrackTitleChanged() {
            ask.running = true;
        }
    }

    Spectrum {
        width: parent.width
    }

    Row {
        width: parent.width
        spacing: 14

        ClippingRectangle {
            id: cover

            width: 92
            height: 92
            radius: 14
            color: Theme.raised

            Icon {
                anchors.fill: parent
                visible: art.status !== Image.Ready
                glyph: "\u{f075a}"
                size: 34
                color: Theme.muted
            }

            Image {
                id: art

                anchors.fill: parent
                source: root.player?.trackArtUrl ?? ""
                sourceSize.width: 184
                sourceSize.height: 184
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }

            // Goes to the player's own window.
            StateLayer {
                anchors.fill: parent
                radius: 0
                acceptedButtons: Qt.LeftButton
                onClicked: {
                    Media.reveal();
                    root.ctx.close();
                }
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - cover.width - parent.spacing
            spacing: 3

            // The name, like the cover, goes to the player's window.
            HoverHandler {
                id: over

                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                onTapped: {
                    Media.reveal();
                    root.ctx.close();
                }
            }

            Text {
                textFormat: Text.PlainText
                width: parent.width
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                text: root.player?.trackTitle || "Nothing playing"
                color: over.hovered ? Theme.accent : Theme.foreground
                font.family: Theme.serif
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }

            Text {
                textFormat: Text.PlainText
                width: parent.width
                visible: text !== ""
                elide: Text.ElideRight
                text: root.player?.trackArtist ?? ""
                color: Theme.muted
                font.family: Theme.serif
                font.pixelSize: 13
            }

            Caption {
                width: parent.width
                elide: Text.ElideRight
                text: (root.player?.identity ?? "").toUpperCase()
            }
        }
    }

    Item {
        width: parent.width
        height: 20
        visible: root.length > 0

        Text {
            textFormat: Text.PlainText
            id: elapsed

            anchors.verticalCenter: parent.verticalCenter
            width: seek.stamp
            text: root.clock(root.position)
            color: Theme.muted
            font.family: Theme.mono
            font.pixelSize: 12
        }

        Item {
            id: seek

            readonly property bool held: area.pressed
            // Where the pointer is along the bar, from 0 to 1.
            property real target: 0
            readonly property real shown: root.length > 0 ? Math.max(0, Math.min(1, root.position / root.length)) : 0
            // Room for either time: a track of hours needs more than one of minutes.
            readonly property real stamp: Math.max(elapsed.implicitWidth, total.implicitWidth) + 10

            anchors.left: elapsed.right
            anchors.right: total.left
            height: parent.height

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 4
                radius: 2
                color: Theme.raised

                Rectangle {
                    width: parent.width * seek.shown
                    height: parent.height
                    radius: 2
                    color: Theme.active
                }
            }

            Rectangle {
                x: (parent.width - width) * seek.shown
                anchors.verticalCenter: parent.verticalCenter
                width: 12
                height: 12
                radius: 6
                color: Theme.foreground
                opacity: area.containsMouse || area.pressed ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.effectsDuration
                    }
                }
            }

            MouseArea {
                id: area

                function aim(x) {
                    seek.target = Math.max(0, Math.min(1, x / width));
                }

                anchors.fill: parent
                enabled: root.player?.canSeek ?? false
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: event => aim(event.x)
                onPositionChanged: event => {
                    if (pressed)
                        aim(event.x);
                }
                onReleased: {
                    root.player.position = seek.target * root.length;
                    root.reported = seek.target * root.length;
                    root.reportedAt = root.now = Date.now();
                }
            }
        }

        Text {
            textFormat: Text.PlainText
            id: total

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: seek.stamp
            horizontalAlignment: Text.AlignRight
            text: root.clock(root.length)
            color: Theme.muted
            font.family: Theme.mono
            font.pixelSize: 12
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 18

        PanelButton {
            anchors.verticalCenter: parent.verticalCenter
            size: 32
            enabled: root.player?.canGoPrevious ?? false
            opacity: enabled ? 1 : 0.4
            glyph: "\u{f04ae}"
            onClicked: root.player.previous()
        }

        Item {
            width: 40
            height: 40
            enabled: root.player?.canTogglePlaying ?? false
            opacity: enabled ? 1 : 0.4

            Rectangle {
                anchors.fill: parent
                radius: 20
                color: Theme.accent
            }

            StateLayer {
                anchors.fill: parent
                tint: Theme.background
                acceptedButtons: Qt.LeftButton
                onClicked: root.player.togglePlaying()
            }

            Icon {
                anchors.fill: parent
                glyph: root.player?.isPlaying ? "\u{f03e4}" : "\u{f040a}"
                size: 19
                color: Theme.background
            }
        }

        PanelButton {
            anchors.verticalCenter: parent.verticalCenter
            size: 32
            enabled: root.player?.canGoNext ?? false
            opacity: enabled ? 1 : 0.4
            glyph: "\u{f04ad}"
            onClicked: root.player.next()
        }
    }
}
