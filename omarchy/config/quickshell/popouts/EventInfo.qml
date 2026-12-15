pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.components
import qs.services

// The details of one event, with a way back to the day and out to Google Calendar.
Item {
    id: root

    required property var ctx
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

    // A reminder means something for an event with a time that is still to
    // come, or that will come round again.
    readonly property bool reminds: !event.allDay && (event.repeats || event.start > Time.now.getTime())
    // The minutes before its start at which it is announced.
    readonly property var leads: Reminders.leads(event)
    // Shift is known only to a popout that has the keyboard, which a pinned
    // one does. The reminder choices borrow the pin while the pointer is on them.
    property bool borrowed: false

    signal closed

    function borrow(on) {
        if (on && !ctx.pinned) {
            ctx.pin();
            borrowed = ctx.pinned;
        } else if (!on && borrowed) {
            borrowed = false;
            ctx.unpin();
        }
    }

    Component.onDestruction: borrow(false)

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
            textFormat: Text.PlainText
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
            textFormat: Text.PlainText
            width: parent.width
            text: root.when
            color: Theme.accent
            font.family: Theme.mono
            font.pixelSize: 12
        }

        Text {
            textFormat: Text.PlainText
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
            height: Math.min(notes.implicitHeight, Math.max(0, root.height - y - 40 - (root.reminds ? 58 : 0)))
            visible: root.event.description !== ""
            contentHeight: notes.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Text {
                textFormat: Text.PlainText
                id: notes

                width: parent.width
                wrapMode: Text.Wrap
                text: root.event.description
                color: Qt.alpha(Theme.foreground, 0.82)
                font.family: Theme.serif
                font.pixelSize: 13
            }
        }

        // How long before its start to be reminded of it: click for one time,
        // shift-click to add or drop another. An event that repeats takes the
        // choice for every occurrence.
        Column {
            width: parent.width
            spacing: 6
            visible: root.reminds

            HoverHandler {
                id: over

                onHoveredChanged: root.borrow(hovered)
            }

            Item {
                width: parent.width
                height: 14

                Caption {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "REMINDER"
                }

                Text {
                    textFormat: Text.PlainText
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: over.hovered ? "shift-click for more than one" : root.event.repeats ? "minutes before, every time" : "minutes before"
                    color: Theme.muted
                    font.family: Theme.serif
                    font.pixelSize: 12
                }
            }

            Rectangle {
                width: parent.width
                height: 30
                radius: 9
                color: Theme.raised

                Row {
                    anchors.fill: parent
                    anchors.margins: 2

                    Repeater {
                        model: Reminders.choices

                        Item {
                            id: pick

                            required property int modelData
                            readonly property bool chosen: modelData < 0 ? root.leads.length === 0 : root.leads.includes(modelData)

                            width: parent.width / Reminders.choices.length
                            height: parent.height

                            Rectangle {
                                anchors.fill: parent
                                radius: 7
                                color: pick.chosen ? Theme.active : "transparent"
                            }

                            StateLayer {
                                anchors.fill: parent
                                radius: 7
                                centred: false
                                acceptedButtons: Qt.LeftButton
                                onClicked: mouse => Reminders.choose(root.event, pick.modelData, (mouse.modifiers & Qt.ShiftModifier) !== 0)
                            }

                            Text {
                                textFormat: Text.PlainText
                                anchors.centerIn: parent
                                text: pick.modelData < 0 ? "Off" : pick.modelData
                                color: pick.chosen ? Theme.background : Theme.foreground
                                font.family: Theme.mono
                                font.pixelSize: 12
                                font.weight: pick.chosen ? Font.DemiBold : Font.Normal
                            }
                        }
                    }
                }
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
