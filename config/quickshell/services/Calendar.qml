pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Events from the user's calendars. Nothing is fetched until the calendar
// popout asks for a range of days, and again when it asks to refresh.
Singleton {
    id: root

    // Occurrences in the range last loaded, in order of start. Times are in
    // milliseconds; an all-day event runs from midnight to midnight.
    property var events: []
    // False while calendars.json lists no calendar.
    property bool configured: true
    property string error: ""
    property var range: null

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

    // Loads the days from one date up to, not including, another. Today and
    // tomorrow always come along, for the next-event note.
    function load(from, to) {
        const low = Math.min(from.getTime(), shift(Time.today, -1).getTime());
        const high = Math.max(to.getTime(), shift(Time.today, 3).getTime());
        range = [new Date(low), new Date(high)];
        refresh();
    }

    function refresh() {
        if (range)
            helper.exec([Quickshell.shellDir + "/scripts/calendar-events.py", iso(range[0]), iso(range[1])]);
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
        Quickshell.execDetached(["xdg-open", link || "https://calendar.google.com/calendar/r/day/" + Qt.formatDate(date, "yyyy/M/d")]);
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
