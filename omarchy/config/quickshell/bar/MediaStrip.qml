pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs
import qs.components
import qs.services

// The cover of the current track, on the bar while a player has one loaded;
// a pause mark lies over it while the track is paused. Hover it for the track,
// a seek bar and the controls; click it to go to the player's window.
Column {
    id: root

    required property var ctx
    readonly property MprisPlayer player: Media.player
    readonly property bool paused: player !== null && !player.isPlaying

    visible: player !== null
    width: Theme.barWidth
    spacing: 1

    Item {
        width: parent.width
        height: 36

        ClippingRectangle {
            anchors.centerIn: parent
            width: 30
            height: 30
            radius: 9
            color: Theme.raised

            Icon {
                anchors.fill: parent
                visible: art.status !== Image.Ready
                glyph: "\u{f075a}"
                size: Theme.iconSize
                color: Theme.muted
            }

            Image {
                id: art

                anchors.fill: parent
                source: root.player?.trackArtUrl ?? ""
                sourceSize.width: 60
                sourceSize.height: 60
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }

            // Darkens the cover so the pause mark reads on any artwork.
            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.5)
                opacity: root.paused ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.effectsDuration
                    }
                }

                Icon {
                    anchors.fill: parent
                    glyph: "\u{f03e4}"
                    size: Theme.iconSize
                    color: "white"
                }
            }

            StateLayer {
                anchors.fill: parent
                radius: 0
                acceptedButtons: Qt.LeftButton
                onContainsMouseChanged: {
                    if (containsMouse)
                        root.ctx.request("media", root);
                }
                onClicked: {
                    Media.reveal();
                    root.ctx.close();
                }
            }
        }
    }

    // Sets the cover apart from the status icons below it.
    Item {
        width: parent.width
        height: 9

        Rectangle {
            anchors.centerIn: parent
            width: 18
            height: 1
            color: Theme.outline
        }
    }
}
