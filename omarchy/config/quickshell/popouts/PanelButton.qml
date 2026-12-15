import QtQuick
import qs
import qs.components

// A small round icon button for use inside a popout.
Item {
    id: root

    property string glyph
    property color color: Theme.foreground
    property int size: 28

    signal clicked

    implicitWidth: size
    implicitHeight: size

    StateLayer {
        id: touch

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        onClicked: root.clicked()
    }

    Icon {
        anchors.fill: parent
        glyph: root.glyph
        size: 16
        color: touch.containsMouse ? Theme.accent : root.color
    }
}
