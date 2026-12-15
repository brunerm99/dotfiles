import QtQuick
import qs

// Hover and press feedback: a tint that fades in, and a ripple from the press.
MouseArea {
    id: root

    property color tint: Theme.foreground
    property real radius: Math.min(width, height) / 2
    // Round targets ripple from their centre so the ripple never leaves the shape.
    property bool centred: true

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

    onPressed: event => {
        ripple.cx = centred ? width / 2 : event.x;
        ripple.cy = centred ? height / 2 : event.y;
        rippling.restart();
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: Qt.alpha(root.tint, root.pressed ? 0.13 : root.containsMouse ? 0.08 : 0)
        clip: !root.centred

        Behavior on color {
            CAnim {}
        }

        Rectangle {
            id: ripple

            property real cx
            property real cy
            property real size

            x: cx - size / 2
            y: cy - size / 2
            width: size
            height: size
            radius: size / 2
            color: root.tint
            opacity: 0
        }
    }

    ParallelAnimation {
        id: rippling

        NumberAnimation {
            target: ripple
            property: "size"
            from: 0
            to: root.centred ? Math.min(root.width, root.height) : Math.max(root.width, root.height) * 2
            duration: Theme.duration(450)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.decelerate
        }

        NumberAnimation {
            target: ripple
            property: "opacity"
            from: 0.18
            to: 0
            duration: Theme.duration(450)
        }
    }
}
