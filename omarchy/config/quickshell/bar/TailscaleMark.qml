pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.components
import qs.services

// Tailscale's nine-dot mark: the middle row and lower centre lit while connected.
Item {
    id: root

    required property var ctx
    readonly property var lit: [0.2, 0.2, 0.2, 1, 1, 1, 0.2, 1, 0.2]

    implicitWidth: Theme.barWidth
    implicitHeight: Theme.barRowHeight

    StateLayer {
        id: touch

        anchors.centerIn: parent
        width: Theme.slot
        height: root.height
        acceptedButtons: Qt.LeftButton
        onContainsMouseChanged: {
            if (containsMouse)
                root.ctx.request("tailscale", root);
        }
        onClicked: root.ctx.toggle("tailscale", root)
    }

    Grid {
        anchors.centerIn: parent
        columns: 3
        spacing: 2

        Repeater {
            model: 9

            Rectangle {
                required property int index

                width: Math.floor((Theme.iconSize - 4) / 3)
                height: width
                radius: width / 2
                color: touch.containsMouse ? Theme.accent : Tailscale.connected ? Theme.foreground : Theme.muted
                opacity: Tailscale.connected ? root.lit[index] : 0.55

                Behavior on color {
                    CAnim {}
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.effectsDuration
                    }
                }
            }
        }
    }
}
