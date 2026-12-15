import QtQuick
import qs
import qs.components

// An on/off switch. It only shows the state: the row it sits in takes the click.
Rectangle {
    id: root

    property bool on: false

    implicitWidth: 34
    implicitHeight: 18
    radius: height / 2
    color: on ? Theme.accent : Theme.raised
    border.width: 1
    border.color: on ? Theme.accent : Theme.outline

    Behavior on color {
        CAnim {}
    }

    Behavior on border.color {
        CAnim {}
    }

    Rectangle {
        x: root.on ? root.width - width - 3 : 3
        anchors.verticalCenter: parent.verticalCenter
        width: 12
        height: 12
        radius: 6
        color: root.on ? Theme.background : Theme.muted

        Behavior on x {
            Anim {
                duration: Theme.spatialFastDuration
                easing.bezierCurve: Theme.spatialFast
            }
        }

        Behavior on color {
            CAnim {}
        }
    }
}
