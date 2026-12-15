pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.components
import qs.services

Column {
    id: root

    required property var ctx

    width: 296
    spacing: 14

    Component.onCompleted: Caffeine.refresh()

    ActionRow {
        width: parent.width
        glyph: Caffeine.on ? "\u{f0176}" : "\u{f06ca}"
        text: "Keep awake"
        onClicked: Caffeine.toggle()
        Toggle { on: Caffeine.on }
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.outline
    }

    Delay {
        label: "SCREENSAVER"
        current: Caffeine.saverSeconds
        onPicked: seconds => Caffeine.setTimeout("screensaver", seconds)
    }

    Delay {
        label: "LOCK SCREEN"
        current: Caffeine.lockSeconds
        onPicked: seconds => Caffeine.setTimeout("lock", seconds)
    }

    component Delay: Column {
        id: delay
        required property string label
        required property int current
        signal picked(int seconds)
        width: root.width
        spacing: 6
        opacity: Caffeine.on ? 0.6 : 1

        Caption {
            text: delay.label + "  ·  " + (delay.current === 0 ? "OFF" : (delay.current / 60).toFixed(1).replace(/\.0$/, "") + " MIN")
        }

        Row {
            width: parent.width
            Repeater {
                model: [0, 60, 150, 300, 600, 900, 1800, 3600]

                Rectangle {
                    id: pick
                    required property int modelData
                    readonly property bool chosen: modelData === delay.current
                    width: delay.width / 8
                    height: 30
                    radius: 8
                    color: chosen ? Theme.active : "transparent"

                    StateLayer {
                        anchors.fill: parent
                        radius: 8
                        centred: false
                        acceptedButtons: Qt.LeftButton
                        onClicked: delay.picked(pick.modelData)
                    }

                    Text {
                        anchors.centerIn: parent
                        text: pick.modelData ? String(pick.modelData / 60) : "Off"
                        color: pick.chosen ? Theme.background : Theme.foreground
                        font.family: Theme.mono
                        font.pixelSize: 12
                    }
                }
            }
        }
    }
}
