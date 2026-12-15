pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.components
import qs.services

// One day, hour by hour: all-day events along the top, the rest as blocks on a
// scrolling timeline. Events that overlap sit side by side.
Item {
    id: root

    required property date day
    required property var events

    readonly property int hourHeight: 32
    readonly property int gutter: 34
    // The shortest an event is drawn, in minutes: a line of text.
    readonly property real least: 16 / hourHeight * 60
    readonly property real dayStart: new Date(day.getFullYear(), day.getMonth(), day.getDate()).getTime()
    readonly property bool today: dayStart === Time.today.getTime()
    readonly property var allDay: events.filter(event => event.allDay)
    readonly property var timed: arrange(events.filter(event => !event.allDay))
    // The stretch of the day its events cover, in minutes from midnight, with
    // some air at each end. A day without any counts from eight.
    readonly property real first: timed.length > 0 ? timed[0].from - 30 : 8 * 60
    readonly property real last: timed.reduce((latest, item) => Math.max(latest, item.to), 0) + 30

    signal opened(var event)

    // Minutes from midnight for each event, and its column among those it overlaps:
    // each takes the first free column, and a run of overlapping events is
    // divided by the most that overlap at once.
    function arrange(list) {
        const items = list.map(event => {
            const from = Math.max(0, (event.start - dayStart) / 60000);
            return {
                event: event,
                from: from,
                to: Math.min(1440, Math.max(from + least, (event.end - dayStart) / 60000)),
                column: 0,
                columns: 1
            };
        });
        let run = [];
        let ends = [];
        const close = () => {
            for (const item of run)
                item.columns = ends.length;
            run = [];
            ends = [];
        };
        for (const item of items) {
            if (run.length > 0 && ends.every(end => end <= item.from))
                close();
            let column = ends.findIndex(end => end <= item.from);
            if (column === -1)
                column = ends.length;
            ends[column] = item.to;
            item.column = column;
            run.push(item);
        }
        close();
        return items;
    }

    // Shows the day from half past seven to eleven at night, or as far as its
    // events stretch it. Where that much does not fit, the view starts at the
    // first event, or just before now.
    function settle() {
        const span = view.height / hourHeight * 60;
        const now = Time.now.getHours() * 60 + Time.now.getMinutes();
        const lead = today ? now - 45 : first;
        const low = Math.min(7.5 * 60, first, lead);
        const high = Math.max(23 * 60, last, today ? now + 45 : 0);
        const from = Math.max(low, Math.min(high - span, lead));
        view.contentY = Math.round(Math.max(0, Math.min(view.contentHeight - view.height, from / 60 * hourHeight)));
    }

    // Once per change, after the day and its events have both arrived. A
    // refresh that brings the same events leaves the view where it was put.
    onDayStartChanged: Qt.callLater(settle)
    onTodayChanged: Qt.callLater(settle)
    onFirstChanged: Qt.callLater(settle)
    onLastChanged: Qt.callLater(settle)
    Component.onCompleted: settle()

    Flow {
        id: banner

        width: parent.width
        spacing: 4

        Repeater {
            model: root.allDay

            Rectangle {
                id: chip

                required property var modelData

                width: Math.min(root.width, label.implicitWidth + 16)
                height: 22
                radius: 7
                color: Qt.alpha(Calendar.tint(modelData.slot), 0.22)

                StateLayer {
                    anchors.fill: parent
                    radius: chip.radius
                    centred: false
                    acceptedButtons: Qt.LeftButton
                    onClicked: root.opened(chip.modelData)
                }

                Text {
                    textFormat: Text.PlainText
                    id: label

                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    text: chip.modelData.title
                    color: Theme.foreground
                    font.family: Theme.serif
                    font.pixelSize: 12
                }
            }
        }
    }

    Flickable {
        id: view

        anchors.top: banner.bottom
        anchors.topMargin: root.allDay.length > 0 ? 6 : 0
        anchors.bottom: parent.bottom
        width: parent.width
        contentHeight: 24 * root.hourHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        onHeightChanged: Qt.callLater(root.settle)

        Repeater {
            model: 24

            Item {
                id: hour

                required property int index

                y: index * root.hourHeight
                width: view.width
                height: root.hourHeight

                Rectangle {
                    x: root.gutter
                    width: parent.width - root.gutter
                    height: 1
                    color: Theme.outline
                    opacity: 0.6
                }

                Text {
                    textFormat: Text.PlainText
                    y: -6
                    width: root.gutter - 8
                    horizontalAlignment: Text.AlignRight
                    visible: hour.index > 0
                    text: String(hour.index).padStart(2, "0")
                    color: Theme.muted
                    font.family: Theme.mono
                    font.pixelSize: 10
                }
            }
        }

        Repeater {
            model: root.timed

            Rectangle {
                id: block

                required property var modelData
                readonly property real lane: (view.width - root.gutter) / modelData.columns
                readonly property color tint: Calendar.tint(modelData.event.slot)
                // With room under the title, its hours go there. A shorter
                // block has just the start, beside the title.
                readonly property bool tall: height >= 34

                x: root.gutter + modelData.column * lane
                y: modelData.from / 60 * root.hourHeight + 1
                width: lane - 2
                height: (modelData.to - modelData.from) / 60 * root.hourHeight - 2
                radius: 6
                color: Qt.alpha(tint, 0.22)
                clip: true

                Rectangle {
                    width: 3
                    height: parent.height
                    color: block.tint
                }

                StateLayer {
                    anchors.fill: parent
                    radius: block.radius
                    centred: false
                    acceptedButtons: Qt.LeftButton
                    onClicked: root.opened(block.modelData.event)
                }

                Text {
                    textFormat: Text.PlainText
                    id: title

                    x: 9
                    // At the top, or centred in a block too short for that,
                    // a touch high and a size down so nothing is clipped.
                    y: Math.min(2, Math.round((block.height - height) / 2) - 1)
                    width: block.width - x - (beside.visible ? beside.width + 12 : 4)
                    elide: Text.ElideRight
                    text: block.modelData.event.title
                    color: Theme.foreground
                    font.family: Theme.serif
                    font.pixelSize: block.height < 18 ? 11 : 12
                    font.weight: Font.DemiBold
                }

                Text {
                    textFormat: Text.PlainText
                    id: beside

                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.baseline: title.baseline
                    visible: !block.tall && block.lane >= 120
                    text: Qt.formatTime(new Date(block.modelData.event.start), "HH:mm")
                    color: Theme.muted
                    font.family: Theme.mono
                    font.pixelSize: 10
                }

                Text {
                    textFormat: Text.PlainText
                    x: 9
                    anchors.top: title.bottom
                    width: block.width - 13
                    visible: block.tall
                    elide: Text.ElideRight
                    text: Qt.formatTime(new Date(block.modelData.event.start), "HH:mm") + " – " + Qt.formatTime(new Date(block.modelData.event.end), "HH:mm")
                    color: Theme.muted
                    font.family: Theme.mono
                    font.pixelSize: 10
                }
            }
        }

        // Now.
        Rectangle {
            x: root.gutter - 3
            y: (Time.now.getHours() * 60 + Time.now.getMinutes()) / 60 * root.hourHeight
            width: view.width - x
            height: 2
            radius: 1
            visible: root.today
            color: Theme.critical

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 7
                height: 7
                radius: 4
                color: Theme.critical
            }
        }
    }
}
