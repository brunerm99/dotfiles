pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.components
import qs.services

// The coffee cup: keeping the desk awake, and what happens when it is left
// alone — after how long, and whether the screen locks and turns off.
Column {
    id: root

    required property var ctx

    width: 270
    spacing: 12

    Component.onCompleted: Caffeine.refresh()

    ActionRow {
        width: parent.width
        glyph: Caffeine.on ? "\u{f0176}" : "\u{f06ca}"
        text: "Keep awake"
        onClicked: Caffeine.toggle()

        Toggle {
            on: Caffeine.on
        }
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.outline
    }

    // Set aside while the cup is on: none of it happens until it is off again.
    Column {
        width: parent.width
        spacing: 8
        opacity: Caffeine.on ? 0.45 : 1

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.effectsDuration
            }
        }

        Item {
            width: parent.width
            height: 14

            Caption {
                anchors.verticalCenter: parent.verticalCenter
                text: "WHEN IDLE FOR"
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: Caffeine.on ? "kept awake" : !Idle.idles ? "nothing happens" : Idle.choices.includes(Idle.minutes) ? "minutes" : Idle.minutes + " minutes"
                color: Theme.muted
                font.family: Theme.serif
                font.pixelSize: 12
            }
        }

        Rectangle {
            width: parent.width
            height: 30
            radius: 9
            color: Theme.raised
            opacity: Idle.idles ? 1 : 0.45

            Row {
                anchors.fill: parent
                anchors.margins: 2

                Repeater {
                    model: Idle.choices

                    Item {
                        id: pick

                        required property int modelData
                        readonly property bool chosen: modelData === Idle.minutes

                        width: parent.width / Idle.choices.length
                        height: parent.height

                        Rectangle {
                            anchors.fill: parent
                            radius: 7
                            color: pick.chosen ? Theme.active : "transparent"
                        }

                        StateLayer {
                            anchors.fill: parent
                            radius: 7
                            centred: false
                            acceptedButtons: Qt.LeftButton
                            onClicked: Idle.setMinutes(pick.modelData)
                        }

                        Text {
                            anchors.centerIn: parent
                            text: pick.modelData
                            color: pick.chosen ? Theme.background : Theme.foreground
                            font.family: Theme.mono
                            font.pixelSize: 12
                            font.weight: pick.chosen ? Font.DemiBold : Font.Normal
                        }
                    }
                }
            }
        }

        Column {
            width: parent.width

            ActionRow {
                width: parent.width
                glyph: "\u{f033e}"
                text: "Lock the screen"
                onClicked: Idle.setLock(!Idle.lock)

                Toggle {
                    on: Idle.lock
                }
            }

            ActionRow {
                width: parent.width
                glyph: "\u{f0d90}"
                text: "Turn the screens off"
                onClicked: Idle.setScreenOff(!Idle.screenOff)

                Toggle {
                    on: Idle.screenOff
                }
            }
        }
    }
}
