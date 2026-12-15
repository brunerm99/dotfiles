pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Networking
import qs
import qs.components
import qs.services

// Wi-Fi on or off, and the networks in range: click one to join or leave it.
// A network that needs a password asks for it in place.
Column {
    id: root

    required property var ctx

    // The network whose password is being asked for, and the one that last failed to join.
    property WifiNetwork asking: null
    property WifiNetwork failed: null

    // These sign in with more than a password, which is the settings tool's job.
    readonly property var enterprise: [WifiSecurityType.Wpa3SuiteB192, WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap, WifiSecurityType.DynamicWep, WifiSecurityType.Leap]

    function status(network) {
        if (network === failed)
            return "Could not connect";
        if (network.state === ConnectionState.Connecting)
            return "Connecting…";
        if (network.state === ConnectionState.Disconnecting)
            return "Disconnecting…";
        if (network.connected)
            return "Connected";
        const security = Net.open(network) ? "Open" : WifiSecurityType.toString(network.security);
        return network.known ? "Saved · " + security : security;
    }

    function pick(network) {
        if (network.connected || network.stateChanging) {
            Net.leave(network);
        } else if (Net.open(network) || (network.known && network !== failed)) {
            asking = null;
            Net.join(network, "");
        } else if (enterprise.includes(network.security)) {
            settings();
        } else {
            asking = asking === network ? null : network;
        }
        failed = null;
    }

    function submit(network, password) {
        if (password === "")
            return;
        asking = null;
        failed = null;
        Net.join(network, password);
    }

    function settings() {
        Quickshell.execDetached(["ghostty", "--class=org.marchall.nmtui", "--title=nmtui", "-e", "nmtui"]);
        ctx.close();
    }

    width: 300
    spacing: 12

    // The adapter lists other networks only while it scans, so scan while open.
    Binding {
        target: Net.wifi
        property: "scannerEnabled"
        value: true
        when: Net.wifi !== null
    }

    // Turning Wi-Fi off empties the list and shrinks the panel away from the
    // pointer, and a password needs the keyboard: a press in here pins it open.
    PointHandler {
        onActiveChanged: {
            if (active)
                root.ctx.pin();
        }
    }

    ActionRow {
        width: parent.width
        visible: Net.wifi !== null
        glyph: Net.wifiOn ? "\u{f05a9}" : "\u{f05aa}"
        text: "Wi-Fi"
        onClicked: Net.setWifi(!Net.wifiOn)

        Toggle {
            on: Net.wifiOn
        }
    }

    Rectangle {
        width: parent.width
        height: 1
        visible: Net.wifi !== null
        color: Theme.outline
    }

    Column {
        width: parent.width
        spacing: 4

        Caption {
            text: "NETWORKS"
        }

        Text {
            textFormat: Text.PlainText
            visible: text !== ""
            text: Net.wired ? "Wired connection on " + Net.wired.name + "." : ""
            color: Theme.muted
            font.family: Theme.serif
            font.pixelSize: 13
        }

        Text {
            textFormat: Text.PlainText
            visible: Net.networks.length === 0
            text: !Net.wifi ? "No Wi-Fi adapter." : !Net.wifiOn ? "Wi-Fi is off." : "Looking for networks…"
            color: Theme.muted
            font.family: Theme.serif
            font.pixelSize: 13
        }

        ListView {
            id: list

            width: parent.width
            height: Math.min(contentHeight, 340)
            clip: true
            spacing: 1
            boundsBehavior: Flickable.StopAtBounds

            model: ScriptModel {
                values: Net.networks
            }

            delegate: Column {
                id: entry

                required property WifiNetwork modelData
                readonly property bool asked: root.asking === modelData

                width: list.width

                Connections {
                    target: entry.modelData

                    function onConnectionFailed() {
                        root.failed = entry.modelData;
                    }
                }

                // A network that drops out of range is gone a moment before its
                // row is, so every reading allows for it.
                ChoiceRow {
                    readonly property WifiNetwork network: entry.modelData

                    width: parent.width
                    glyph: network ? Net.glyph(network) : ""
                    title: network?.name ?? ""
                    detail: network ? root.status(network) : ""
                    chosen: network?.connected ?? false
                    hint: !network || network.stateChanging ? "" : network.connected ? "Disconnect" : "Connect"
                    onClicked: {
                        if (network)
                            root.pick(network);
                    }
                }

                // The height is spelled out: an emptied Loader keeps its last size.
                Loader {
                    width: parent.width
                    height: entry.asked ? 42 : 0
                    active: entry.asked

                    sourceComponent: Item {
                        // Typing needs the keyboard, which only a pinned popout holds.
                        Component.onCompleted: {
                            root.ctx.pin();
                            secret.forceActiveFocus();
                        }

                        Rectangle {
                            x: 36
                            width: parent.width - x
                            height: 34
                            radius: 10
                            color: Theme.raised
                            border.width: 1
                            border.color: secret.activeFocus ? Qt.alpha(Theme.accent, 0.7) : Theme.outline

                            TextInput {
                                id: secret

                                property bool shown: false

                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.right: eye.left
                                anchors.verticalCenter: parent.verticalCenter
                                clip: true
                                echoMode: shown ? TextInput.Normal : TextInput.Password
                                passwordCharacter: "•"
                                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                                color: Theme.foreground
                                selectionColor: Qt.alpha(Theme.accent, 0.45)
                                selectedTextColor: Theme.foreground
                                font.family: Theme.mono
                                font.pixelSize: 14

                                Keys.onReturnPressed: root.submit(entry.modelData, text)
                                Keys.onEnterPressed: root.submit(entry.modelData, text)
                                Keys.onEscapePressed: root.asking = null

                                Text {
                                    textFormat: Text.PlainText
                                    visible: secret.text === ""
                                    text: "Password, then Enter"
                                    color: Theme.muted
                                    font.family: Theme.serif
                                    font.pixelSize: 14
                                }
                            }

                            PanelButton {
                                id: eye

                                anchors.right: parent.right
                                anchors.rightMargin: 3
                                anchors.verticalCenter: parent.verticalCenter
                                glyph: secret.shown ? "\u{f0209}" : "\u{f0208}"
                                color: Theme.muted
                                onClicked: secret.shown = !secret.shown
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.outline
    }

    ActionRow {
        width: parent.width
        text: "Network settings"
        onClicked: root.settings()
    }
}
