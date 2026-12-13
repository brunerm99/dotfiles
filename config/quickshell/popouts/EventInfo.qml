pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.components
import qs.services

// The details of one event, with a way back to the day and out to Google Calendar.
Item {
    id: root

    required property var event

    readonly property date start: new Date(event.start)
    // An all-day event ends at the midnight after its last day.
    readonly property date end: new Date(event.allDay ? event.end - 1 : event.end)
    readonly property bool oneDay: Qt.formatDate(start, "yyyyMMdd") === Qt.formatDate(end, "yyyyMMdd")
    readonly property string when: {
        const from = Qt.formatDate(start, "ddd d MMM");
        if (event.allDay)
            return oneDay ? from + " · all day" : from + " – " + Qt.formatDate(end, "ddd d MMM");
        return from + " · " + Qt.formatTime(start, "HH:mm") + " – " + (oneDay ? "" : Qt.formatDate(end, "ddd d MMM") + " ") + Qt.formatTime(end, "HH:mm");
    }

    signal closed

    Column {
        width: parent.width
        spacing: 8

        Item {
            width: parent.width
            height: 28

            PanelButton {
                id: back

                glyph: "\u{f0141}"
                onClicked: root.closed()
            }

            Rectangle {
                anchors.left: back.right
                anchors.leftMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                width: 8
                height: 8
                radius: 4
                color: Calendar.tint(root.event.slot)
            }

            Caption {
                anchors.left: back.right
                anchors.leftMargin: 22
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: root.event.calendar.toUpperCase()
            }
        }

        Text {
            width: parent.width
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            text: root.event.title
            color: Theme.foreground
            font.family: Theme.serif
            font.pixelSize: 16
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            text: root.when
            color: Theme.accent
            font.family: Theme.mono
            font.pixelSize: 12
        }

        Text {
            width: parent.width
            visible: root.event.location !== ""
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            text: "\u{f034e}  " + root.event.location
            color: Theme.muted
            font.family: Theme.serif
            font.pixelSize: 13
        }

        // The notes, scrolling once they outgrow the room above the button.
        Flickable {
            width: parent.width
            height: Math.min(notes.implicitHeight, Math.max(0, root.height - y - 40))
            visible: root.event.description !== ""
            contentHeight: notes.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Text {
                id: notes

                width: parent.width
                wrapMode: Text.Wrap
                textFormat: Text.StyledText
                text: root.event.description.replace(/\n/g, "<br/>")
                color: Qt.alpha(Theme.foreground, 0.82)
                linkColor: Theme.accent
                font.family: Theme.serif
                font.pixelSize: 13
                onLinkActivated: link => Qt.openUrlExternally(link)
            }
        }

        ActionRow {
            width: parent.width
            glyph: "\u{f03cc}"
            text: "Open in Google Calendar"
            onClicked: Calendar.web(root.start, root.event.link)
        }
    }
}
