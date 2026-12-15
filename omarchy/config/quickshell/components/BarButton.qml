import QtQuick
import qs

// One icon slot on the bar. Hovering asks the frame for this button's popout
// (or, with none, lets an open one close).
Item {
    id: root

    required property var ctx
    property string glyph
    property color color: Theme.foreground
    property string popout: ""
    readonly property alias hovered: touch.containsMouse

    signal clicked
    signal rightClicked
    signal middleClicked
    signal scrolled(int steps)

    implicitWidth: Theme.barWidth
    implicitHeight: Theme.barRowHeight

    StateLayer {
        id: touch

        anchors.centerIn: parent
        width: Theme.slot
        height: root.height

        onContainsMouseChanged: {
            if (containsMouse)
                root.ctx.request(root.popout, root);
        }
        onClicked: event => {
            if (event.button === Qt.RightButton)
                root.rightClicked();
            else if (event.button === Qt.MiddleButton)
                root.middleClicked();
            else
                root.clicked();
        }
        onWheel: event => root.scrolled(event.angleDelta.y > 0 ? 1 : -1)
    }

    Icon {
        anchors.centerIn: parent
        glyph: root.glyph
        color: touch.containsMouse ? Theme.accent : root.color
    }
}
