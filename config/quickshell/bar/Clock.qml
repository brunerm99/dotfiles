import QtQuick
import qs
import qs.components
import qs.services

// Day and time, stacked. Hover or click for the calendar and world clock.
Item {
    id: root

    required property var ctx

    implicitWidth: Theme.barWidth
    implicitHeight: column.implicitHeight + 14

    StateLayer {
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        radius: 12
        centred: false
        acceptedButtons: Qt.LeftButton
        onContainsMouseChanged: {
            if (containsMouse)
                root.ctx.request("time", root);
        }
        onClicked: root.ctx.toggle("time", root)
    }

    Column {
        id: column

        anchors.centerIn: parent
        spacing: -1

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(Time.now, "ddd").toUpperCase()
            color: Theme.muted
            font.family: Theme.mono
            font.pixelSize: 9
            font.letterSpacing: 1
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(Time.now, "dd")
            color: Theme.muted
            font.family: Theme.mono
            font.pixelSize: 12
        }

        Item {
            width: 1
            height: 5
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(Time.now, "HH")
            color: Theme.foreground
            font.family: Theme.mono
            font.pixelSize: 17
            font.weight: Font.DemiBold
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(Time.now, "mm")
            color: Theme.accent
            font.family: Theme.mono
            font.pixelSize: 17
            font.weight: Font.DemiBold
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(Time.now, "ss")
            color: Theme.muted
            font.family: Theme.mono
            font.pixelSize: 10
        }
    }
}
