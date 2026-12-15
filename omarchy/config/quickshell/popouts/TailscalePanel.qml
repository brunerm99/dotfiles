pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.components
import qs.services

// This device and the other machines on the tailnet.
Column {
    id: root

    required property var ctx

    property string copied: ""

    readonly property var osGlyphs: ({
            "linux": "\u{f033d}",
            "macos": "\u{f0035}",
            "ios": "\u{f0037}",
            "windows": "\u{f05b3}",
            "android": "\u{f0032}"
        })

    function copy(value, label) {
        Quickshell.execDetached(["wl-copy", value]);
        copied = label;
        forget.restart();
    }

    function seen(peer) {
        if (peer.online)
            return "online";
        const then = Date.parse(peer.lastSeen);
        if (!peer.lastSeen || peer.lastSeen.startsWith("0001-") || isNaN(then))
            return "offline";
        const seconds = Math.max(0, (Time.now.getTime() - then) / 1000);
        if (seconds < 3600)
            return "seen " + Math.max(1, Math.floor(seconds / 60)) + "m ago";
        if (seconds < 172800)
            return "seen " + Math.floor(seconds / 3600) + "h ago";
        return "seen " + Math.floor(seconds / 86400) + "d ago";
    }

    width: 340
    spacing: 12

    Component.onCompleted: Tailscale.refresh()

    Timer {
        id: forget

        interval: 1800
        onTriggered: root.copied = ""
    }

    Item {
        width: parent.width
        height: 42

        Column {
            anchors.left: parent.left
            anchors.right: copyOwn.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                textFormat: Text.PlainText
                width: parent.width
                elide: Text.ElideRight
                text: Tailscale.me?.name ?? "Tailscale"
                color: Theme.foreground
                font.family: Theme.serif
                font.pixelSize: 17
                font.weight: Font.Bold
            }

            Text {
                textFormat: Text.PlainText
                width: parent.width
                elide: Text.ElideRight
                text: root.copied !== "" ? "Copied " + root.copied : (Tailscale.connected ? "Connected" : Tailscale.state === "NeedsLogin" ? "Needs login" : Tailscale.state) + (Tailscale.me?.ip ? " · " + Tailscale.me.ip : "")
                color: root.copied !== "" ? Theme.good : Theme.muted
                font.family: Theme.mono
                font.pixelSize: 12
            }
        }

        PanelButton {
            id: copyOwn

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: !!Tailscale.me?.ip
            glyph: "\u{f018f}"
            onClicked: root.copy(Tailscale.me.ip, "this device's IP")
        }
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.outline
    }

    Item {
        width: parent.width
        height: 14

        Text {
            textFormat: Text.PlainText
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "MACHINES"
            color: Theme.muted
            font.family: Theme.mono
            font.pixelSize: 11
            font.weight: Font.Bold
            font.letterSpacing: 1.5
        }

        Text {
            textFormat: Text.PlainText
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: Tailscale.online + " online · " + (Tailscale.peers.length - Tailscale.online) + " offline"
            color: Theme.muted
            font.family: Theme.serif
            font.pixelSize: 12
        }
    }

    Text {
        textFormat: Text.PlainText
        visible: Tailscale.peers.length === 0
        text: Tailscale.connected ? "No other machines on this tailnet." : "Tailscale is disconnected."
        color: Theme.muted
        font.family: Theme.serif
        font.pixelSize: 13
    }

    Flickable {
        width: parent.width
        height: Math.min(contentHeight, 420)
        contentHeight: list.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: list

            width: parent.width
            spacing: 1

            Repeater {
                model: Tailscale.peers

                Item {
                    id: peer

                    required property var modelData

                    width: list.width
                    height: 46

                    HoverHandler {
                        id: hover
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: 10
                        color: hover.hovered ? Theme.raised : "transparent"

                        Behavior on color {
                            CAnim {}
                        }
                    }

                    Rectangle {
                        id: dot

                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8
                        height: 8
                        radius: 4
                        color: peer.modelData.online ? Theme.good : Qt.alpha(Theme.muted, 0.5)
                    }

                    Icon {
                        id: os

                        anchors.left: dot.right
                        anchors.verticalCenter: parent.verticalCenter
                        glyph: root.osGlyphs[peer.modelData.os] ?? "\u{f01c4}"
                        size: 16
                        color: peer.modelData.online ? Theme.foreground : Theme.muted
                    }

                    Column {
                        anchors.left: os.right
                        anchors.right: actions.left
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            textFormat: Text.PlainText
                            width: parent.width
                            elide: Text.ElideRight
                            text: peer.modelData.name
                            color: peer.modelData.online ? Theme.foreground : Theme.muted
                            font.family: Theme.serif
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }

                        Text {
                            textFormat: Text.PlainText
                            width: parent.width
                            elide: Text.ElideRight
                            text: [peer.modelData.ip, root.seen(peer.modelData)].filter(part => part !== "").join(" · ")
                            color: Theme.muted
                            font.family: Theme.mono
                            font.pixelSize: 11
                        }
                    }

                    Row {
                        id: actions

                        anchors.right: parent.right
                        anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        opacity: hover.hovered ? 1 : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Theme.effectsDuration
                            }
                        }

                        PanelButton {
                            visible: peer.modelData.canSend && !!(peer.modelData.dns || peer.modelData.ip)
                            glyph: "\u{f048a}"
                            onClicked: {
                                root.ctx.close();
                                Quickshell.execDetached(["omarchy", "tailscale", "send", peer.modelData.dns || peer.modelData.ip]);
                            }
                        }

                        PanelButton {
                            visible: peer.modelData.ip !== ""
                            glyph: "\u{f018f}"
                            onClicked: root.copy(peer.modelData.ip, peer.modelData.name + "'s IP")
                        }
                    }
                }
            }
        }
    }
}
