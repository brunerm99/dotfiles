import QtQuick
import qs
import qs.services

// A read-only preview. Only the Omarchy notification service executes actions.
Rectangle {
    id: root

    required property var entry
    readonly property int minutes: Math.max(0, Math.floor((Time.now.getTime() / 1000 - entry.ts) / 60))

    implicitHeight: content.implicitHeight + 24
    radius: 14
    color: Theme.raised
    border.color: entry.urgency === 2 ? Theme.critical : "transparent"

    Column {
        id: content
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 3

        Item {
            width: parent.width
            height: 16
            Caption {
                anchors.left: parent.left
                anchors.right: age.left
                anchors.rightMargin: 8
                elide: Text.ElideRight
                text: String(root.entry.app || "Notification").toUpperCase()
            }
            Text {
                id: age
                anchors.right: parent.right
                text: root.minutes < 1 ? "now" : root.minutes < 60 ? root.minutes + "m" : Math.floor(root.minutes / 60) + "h"
                color: Theme.muted
                font.family: Theme.mono
                font.pixelSize: 11
            }
        }

        Text {
            width: parent.width
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: String(root.entry.summary || "")
            color: Theme.foreground
            font.family: Theme.serif
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            visible: text !== ""
            wrapMode: Text.Wrap
            maximumLineCount: 6
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: String(root.entry.body || "").replace(/<br\s*\/?>/gi, "\n").replace(/<[^>]+>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&amp;/g, "&")
            color: Qt.alpha(Theme.foreground, 0.82)
            font.family: Theme.serif
            font.pixelSize: 13
        }
    }
}
