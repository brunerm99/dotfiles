import QtQuick
import qs
import qs.components

// A full-width row in a popout that does one thing when clicked. Anything
// declared inside it, such as a Toggle, sits at its right edge.
Item {
    id: root

    property string text
    property string glyph: ""
    default property alias trailing: slot.data

    signal clicked

    implicitWidth: 270
    implicitHeight: 32

    StateLayer {
        anchors.fill: parent
        radius: 10
        centred: false
        acceptedButtons: Qt.LeftButton
        onClicked: root.clicked()
    }

    Icon {
        visible: root.glyph !== ""
        width: 28
        height: parent.height
        glyph: root.glyph
        size: 16
    }

    Text {
        textFormat: Text.PlainText
        anchors.left: parent.left
        anchors.leftMargin: root.glyph !== "" ? 36 : 10
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        color: Theme.foreground
        font.family: Theme.serif
        font.pixelSize: 14
    }

    Row {
        id: slot

        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
    }
}
