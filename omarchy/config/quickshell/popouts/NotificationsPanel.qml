pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.bar
import qs.services

// Behind the bell: live alerts and recent history, and do not disturb.
Column {
    id: root

    required property var ctx

    width: 380
    spacing: 12

    Item {
        width: parent.width
        height: 20

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Notifications"
            color: Theme.foreground
            font.family: Theme.serif
            font.pixelSize: 15
            font.weight: Font.DemiBold
        }

        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: Notifs.entries.length > 0
            text: Notifs.entries.length
            color: Theme.muted
            font.family: Theme.mono
            font.pixelSize: 12
        }
    }

    Tray {
        ctx: root.ctx
        width: parent.width
    }

    ActionRow {
        width: parent.width
        glyph: "\u{f009b}"
        text: "Do not disturb"
        onClicked: Notifs.toggleDnd()

        Toggle {
            on: Notifs.dnd
        }
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.outline
    }

    Text {
        visible: Notifs.entries.length === 0
        text: "Nothing waiting."
        color: Theme.muted
        font.family: Theme.serif
        font.pixelSize: 13
    }

    ListView {
        id: list

        width: parent.width
        height: Math.min(contentHeight, 375)
        visible: Notifs.entries.length > 0
        clip: true
        spacing: 8
        boundsBehavior: Flickable.StopAtBounds

        model: ScriptModel {
            values: Notifs.entries
        }

        delegate: NotificationCard {
            required property var modelData

            width: list.width
            entry: modelData
        }
    }

    ActionRow {
        width: parent.width
        visible: Notifs.count > 0
        glyph: "\u{f05e9}"
        text: "Dismiss active notifications"
        onClicked: Notifs.clear()
    }
}
