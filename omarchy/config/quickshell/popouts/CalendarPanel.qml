pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.components
import qs.services

// The calendar: what comes next, the month, and the picked day hour by hour.
// Click a day for its schedule, and an event for its details.
Column {
    id: root

    required property var ctx
    // The height the screen leaves for the whole panel.
    required property real room

    property int monthOffset: 0
    // The day whose schedule shows: today, until another is clicked.
    property date picked: Time.today
    // The event whose details show in place of the schedule.
    property var opened: null
    // The last asking from outside that was answered.
    property string answered: ""

    readonly property date month: new Date(Time.today.getFullYear(), Time.today.getMonth() + monthOffset, 1)
    readonly property int firstDay: Qt.locale().firstDayOfWeek % 7
    readonly property date gridStart: new Date(month.getFullYear(), month.getMonth(), 1 - (month.getDay() - firstDay + 7) % 7)
    readonly property var days: {
        const today = Time.today.getTime();
        const chosen = picked.getTime();
        const out = [];
        for (let i = 0; i < 42; i++) {
            const date = Calendar.shift(gridStart, i);
            out.push({
                date: date,
                number: date.getDate(),
                inMonth: date.getMonth() === month.getMonth(),
                today: date.getTime() === today,
                picked: date.getTime() === chosen,
                busy: Calendar.on(date).length > 0
            });
        }
        return out;
    }
    readonly property var agenda: Calendar.on(picked)

    // How long until a moment, in words.
    function until(when) {
        const minutes = Math.round((when - Time.now.getTime()) / 60000);
        if (minutes < 1)
            return "now";
        if (minutes < 60)
            return "in " + minutes + " min";
        return "in " + Math.floor(minutes / 60) + " h" + (minutes % 60 ? " " + minutes % 60 + " min" : "");
    }

    function pick(date) {
        opened = null;
        picked = date;
    }

    function show(event) {
        const start = new Date(event.start);
        picked = new Date(start.getFullYear(), start.getMonth(), start.getDate());
        opened = event;
    }

    // Shows an event asked for from outside, once it is among those loaded.
    // Each asking is answered once, so a refresh does not reopen the event.
    function seek() {
        if (Calendar.wanted === answered)
            return;
        const event = Calendar.events.find(each => each.id === Calendar.wanted);
        if (Calendar.wanted !== "" && !event)
            return;
        answered = Calendar.wanted;
        if (event) {
            monthOffset = 0;
            show(event);
        }
    }

    width: 330
    spacing: 12

    onGridStartChanged: Calendar.load(gridStart, Calendar.shift(gridStart, 42))
    Component.onCompleted: {
        Calendar.load(gridStart, Calendar.shift(gridStart, 42));
        seek();
    }
    // Closed, only the days around today stay loaded.
    Component.onDestruction: Calendar.asked = null

    Connections {
        target: Calendar

        function onWantedChanged() {
            root.seek();
        }

        function onEventsChanged() {
            root.seek();
        }
    }

    Timer {
        interval: 300000
        running: true
        repeat: true
        onTriggered: Calendar.refresh()
    }

    // ---- now
    Item {
        width: parent.width
        height: 42

        Text {
            textFormat: Text.PlainText
            id: big

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatTime(Time.now, "HH:mm")
            color: Theme.foreground
            font.family: Theme.mono
            font.pixelSize: 34
        }

        Text {
            textFormat: Text.PlainText
            anchors.left: big.right
            anchors.baseline: big.baseline
            text: Qt.formatDateTime(Time.now, ":ss")
            color: Theme.muted
            font.family: Theme.mono
            font.pixelSize: 15
        }

        Column {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                textFormat: Text.PlainText
                anchors.right: parent.right
                text: Qt.formatDateTime(Time.now, "dddd")
                color: Theme.foreground
                font.family: Theme.serif
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }

            Text {
                textFormat: Text.PlainText
                anchors.right: parent.right
                text: Qt.formatDateTime(Time.now, "d MMMM yyyy")
                color: Theme.muted
                font.family: Theme.serif
                font.pixelSize: 13
            }
        }
    }

    // ---- what comes next
    Item {
        width: parent.width
        height: 30
        visible: Calendar.next !== null

        Rectangle {
            anchors.fill: parent
            radius: 10
            color: Theme.raised
        }

        StateLayer {
            anchors.fill: parent
            radius: 10
            centred: false
            acceptedButtons: Qt.LeftButton
            onClicked: root.show(Calendar.next)
        }

        Rectangle {
            id: dot

            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: Calendar.next ? Calendar.tint(Calendar.next.slot) : Theme.accent
        }

        Text {
            textFormat: Text.PlainText
            anchors.left: dot.right
            anchors.leftMargin: 8
            anchors.right: soon.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: Calendar.next?.title ?? ""
            color: Theme.foreground
            font.family: Theme.serif
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }

        Text {
            textFormat: Text.PlainText
            id: soon

            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: Calendar.next ? Qt.formatTime(new Date(Calendar.next.start), "HH:mm") + " · " + root.until(Calendar.next.start) : ""
            color: Theme.accent
            font.family: Theme.mono
            font.pixelSize: 11
        }
    }

    Rule {}

    // ---- month
    Column {
        width: parent.width
        spacing: 4

        Item {
            width: parent.width
            height: 28

            Text {
                textFormat: Text.PlainText
                anchors.left: parent.left
                anchors.leftMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDate(root.month, "MMMM yyyy")
                color: root.monthOffset === 0 ? Theme.foreground : Theme.accent
                font.family: Theme.serif
                font.pixelSize: 14
                font.weight: Font.DemiBold

                // Back to this month, and to today.
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.monthOffset = 0;
                        root.pick(Time.today);
                    }
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter

                PanelButton {
                    glyph: "\u{f0141}"
                    onClicked: root.monthOffset--
                }

                PanelButton {
                    glyph: "\u{f0142}"
                    onClicked: root.monthOffset++
                }
            }
        }

        Row {
            Repeater {
                model: 7

                Text {
                    textFormat: Text.PlainText
                    required property int index

                    width: root.width / 7
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.locale().dayName((index + root.firstDay) % 7, Locale.ShortFormat).slice(0, 2)
                    color: Theme.muted
                    font.family: Theme.mono
                    font.pixelSize: 11
                }
            }
        }

        Grid {
            columns: 7

            Repeater {
                model: root.days

                Item {
                    id: day

                    required property var modelData

                    width: root.width / 7
                    height: 30

                    // Today is filled; a picked day that is not today is ringed.
                    Rectangle {
                        anchors.centerIn: parent
                        width: 27
                        height: 27
                        radius: 14
                        color: day.modelData.today ? Theme.active : "transparent"
                        border.width: day.modelData.picked && !day.modelData.today ? 1.5 : 0
                        border.color: Theme.accent
                    }

                    StateLayer {
                        anchors.centerIn: parent
                        width: 27
                        height: 27
                        acceptedButtons: Qt.LeftButton
                        onClicked: root.pick(day.modelData.date)
                    }

                    Text {
                        textFormat: Text.PlainText
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: day.modelData.busy ? -2 : 0
                        text: day.modelData.number
                        color: day.modelData.today ? Theme.background : day.modelData.inMonth ? Theme.foreground : Qt.alpha(Theme.muted, 0.45)
                        font.family: Theme.mono
                        font.pixelSize: 13
                        font.weight: day.modelData.today ? Font.DemiBold : Font.Normal
                    }

                    // A day with something on it.
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 22
                        width: 4
                        height: 4
                        radius: 2
                        visible: day.modelData.busy
                        color: day.modelData.today ? Theme.background : Theme.accent
                        opacity: day.modelData.inMonth ? 1 : 0.45
                    }
                }
            }
        }

        WheelHandler {
            onWheel: event => root.monthOffset += event.angleDelta.y > 0 ? -1 : 1
        }
    }

    Rule {}

    // ---- the picked day
    Item {
        width: parent.width
        height: 24

        Text {
            textFormat: Text.PlainText
            anchors.left: parent.left
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: root.picked.getTime() === Time.today.getTime() ? "Today" : Qt.formatDate(root.picked, "dddd d MMMM")
            color: Theme.foreground
            font.family: Theme.serif
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }

        Text {
            textFormat: Text.PlainText
            anchors.right: web.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: Calendar.error !== "" ? Calendar.error : root.agenda.length === 1 ? "1 event" : root.agenda.length + " events"
            visible: Calendar.configured
            color: Calendar.error !== "" ? Theme.critical : Theme.muted
            font.family: Theme.serif
            font.pixelSize: 12
        }

        // The picked day, in Google Calendar.
        PanelButton {
            id: web

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            glyph: "\u{f03cc}"
            color: Theme.muted
            onClicked: {
                Calendar.web(root.picked, "");
                root.ctx.close();
            }
        }
    }

    // The schedule takes what room is left under the month, up to some
    // sixteen hours of the day.
    Item {
        width: parent.width
        height: Calendar.configured ? Math.max(250, Math.min(520, root.room - y)) : 0
        visible: Calendar.configured

        DaySchedule {
            anchors.fill: parent
            visible: Calendar.configured && root.opened === null
            day: root.picked
            events: root.agenda
            onOpened: event => root.opened = event
        }

        Loader {
            anchors.fill: parent
            active: root.opened !== null

            sourceComponent: EventInfo {
                ctx: root.ctx
                event: root.opened
                onClosed: root.opened = null
            }
        }
    }

    component Rule: Rectangle {
        width: root.width
        height: 1
        color: Theme.outline
    }
}
