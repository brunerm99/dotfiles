pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Events from the user's calendars. The days around today are kept loaded, for
// the next-event note and for reminders; the calendar popout asks for more.
Singleton {
    id: root

    // Occurrences in the range last loaded, in order of start. Times are in
    // milliseconds; an all-day event runs from midnight to midnight.
    property var events: []
    // False while calendars.json lists no calendar.
    property bool configured: true
    property string error: ""
    // The days the calendar popout shows, while it is open.
    property var asked: null
    // The id of an event for the popout to show, as a click on its reminder
    // asks. It stands for a moment: long enough for the popout to open, on
    // every screen that opens one.
    property string wanted: ""

    // The next event still to start, if it starts within a day.
    readonly property var next: {
        const now = Time.now.getTime();
        return events.find(event => !event.allDay && event.start > now && event.start - now < 86400000) ?? null;
    }

    function iso(date) {
        return Qt.formatDate(date, "yyyy-MM-dd");
    }

    function shift(date, days) {
        return new Date(date.getFullYear(), date.getMonth(), date.getDate() + days);
    }

    // Loads the days from one date up to, not including, another.
    function load(from, to) {
        asked = [from, to];
        refresh();
    }

    // Yesterday to the day after tomorrow always come along.
    function refresh() {
        const low = Math.min(asked ? asked[0].getTime() : Infinity, shift(Time.today, -1).getTime());
        const high = Math.max(asked ? asked[1].getTime() : 0, shift(Time.today, 3).getTime());
        helper.exec([Shell.python, Quickshell.shellDir + "/scripts/calendar-events.py", iso(new Date(low)), iso(new Date(high))]);
    }

    // Opens the calendar popout on one event.
    function reveal(id) {
        wanted = id;
        forget.restart();
        Shell.visible = true;
        Shell.show("time");
    }

    Timer {
        id: forget

        interval: 2000
        onTriggered: root.wanted = ""
    }

    IpcHandler {
        target: "calendar"

        function reveal(id: string): void {
            root.reveal(id);
        }
    }

    // The events that touch one day.
    function on(date) {
        const low = shift(date, 0).getTime();
        const high = shift(date, 1).getTime();
        return events.filter(event => event.end > low && event.start < high);
    }

    // One colour per calendar, in the order they are listed.
    function tint(slot) {
        return [Theme.accent, Theme.good, Theme.warning, Theme.critical, Theme.muted][slot % 5];
    }

    // Opens Google Calendar: on the event's own page if it gave one, or else on its day.
    function web(date, link) {
        Quickshell.execDetached(["xdg-open", /^https:\/\//i.test(link) ? link : "https://calendar.google.com/calendar/r/day/" + Qt.formatDate(date, "yyyy/M/d")]);
    }

    // In the background the helper downloads at most this often; with the
    // popout open, it is asked more often and its own cache sets the pace.
    Timer {
        interval: 900000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    // The helper answers at once from its cache, and again if it had to download.
    Process {
        id: helper

        stdout: SplitParser {
            onRead: line => {
                try {
                    const answer = JSON.parse(line);
                    root.events = answer.events;
                    root.configured = answer.configured;
                    root.error = answer.error;
                } catch (error) {}
            }
        }
    }
}
