import QtQuick
import qs
import qs.components

// A device in a popout list: an icon, a name and a line of detail. The one in
// use is raised and ticked; clicking a row acts on it.
Item {
    id: root

    property string glyph
    property string title
    property string detail
    property bool chosen: false
    // What a click would do, shown at the right while the pointer is on the row.
    property string hint: ""

    signal clicked

    implicitWidth: 270
    implicitHeight: 42
    opacity: enabled ? 1 : 0.45

    Behavior on opacity {
        NumberAnimation {
            duration: Theme.effectsDuration
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: root.chosen ? Theme.raised : "transparent"

        Behavior on color {
            CAnim {}
        }
    }

    StateLayer {
        id: touch

        anchors.fill: parent
        radius: 10
        centred: false
        acceptedButtons: Qt.LeftButton
        onClicked: root.clicked()
    }

    Icon {
        width: 28
        height: parent.height
        glyph: root.glyph
        size: 16
        color: root.chosen ? Theme.accent : Theme.muted
    }

    Column {
        anchors.left: parent.left
        anchors.leftMargin: 36
        anchors.right: parent.right
        anchors.rightMargin: action.visible ? action.width + 18 : root.chosen ? 30 : 10
        anchors.verticalCenter: parent.verticalCenter

        Text {
            textFormat: Text.PlainText
            width: parent.width
            elide: Text.ElideRight
            text: root.title
            color: Theme.foreground
            font.family: Theme.serif
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }

        Text {
            textFormat: Text.PlainText
            width: parent.width
            visible: text !== ""
            elide: Text.ElideRight
            text: root.detail
            color: Theme.muted
            font.family: Theme.serif
            font.pixelSize: 12
        }
    }

    Text {
        textFormat: Text.PlainText
        id: action

        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        visible: touch.containsMouse && root.hint !== ""
        text: root.hint
        color: Theme.accent
        font.family: Theme.mono
        font.pixelSize: 11
    }

    Icon {
        anchors.right: parent.right
        anchors.rightMargin: 4
        width: 24
        height: parent.height
        visible: root.chosen && !action.visible
        glyph: "\u{f012c}"
        size: 15
        color: Theme.accent
    }
}
