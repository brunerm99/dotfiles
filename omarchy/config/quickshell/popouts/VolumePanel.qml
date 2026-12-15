import QtQuick
import Quickshell
import qs

// Sound out and sound in, each with its level and its choice of device.
Column {
    id: root

    required property var ctx

    width: 300
    spacing: 12

    AudioSection {
        width: parent.width
        output: true
    }

    AudioSection {
        width: parent.width
        output: false
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.outline
    }

    ActionRow {
        width: parent.width
        text: "Open audio settings"
        onClicked: {
            Quickshell.execDetached(["omarchy", "shell", "shell", "summon", "omarchy.audio"]);
            root.ctx.close();
        }
    }
}
