pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.components
import qs.services

// Behind the bell: every notification not yet dismissed, and do not disturb.
Column {
    id: root

    required property var ctx

    width: 380
    spacing: 12

    // Dismissing a card shrinks the list out from under the pointer, which
    // would close a hover-opened popout. A press in here pins it open instead.
    PointHandler {
        onActiveChanged: {
            if (active)
                root.ctx.pin();
        }
    }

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
            visible: Notifs.count > 0
            text: Notifs.count
            color: Theme.muted
            font.family: Theme.mono
            font.pixelSize: 12
        }
    }

    ActionRow {
        width: parent.width
        glyph: "\u{f009b}"
        text: "Do not disturb"
        onClicked: Notifs.dnd = !Notifs.dnd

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
        visible: Notifs.count === 0
        text: "Nothing waiting."
        color: Theme.muted
        font.family: Theme.serif
        font.pixelSize: 13
    }

    ListView {
        id: list

        width: parent.width
        height: Math.min(contentHeight, 470)
        visible: Notifs.count > 0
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

        remove: Transition {
            NumberAnimation {
                property: "x"
                to: list.width
                duration: 200
            }

            NumberAnimation {
                property: "opacity"
                to: 0
                duration: 200
            }
        }

        displaced: Transition {
            Anim {
                property: "y"
                duration: Theme.spatialFastDuration
            }

            NumberAnimation {
                properties: "x"
                to: 0
                duration: Theme.effectsDuration
            }

            NumberAnimation {
                property: "opacity"
                to: 1
                duration: Theme.effectsDuration
            }
        }
    }

    ActionRow {
        width: parent.width
        visible: Notifs.count > 0
        glyph: "\u{f05e9}"
        text: "Clear all"
        onClicked: Notifs.clear()
    }
}
