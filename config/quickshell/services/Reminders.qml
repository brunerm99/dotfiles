pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Reminders for calendar events: a notification some minutes before each one
// starts. Half an hour, unless the event has been given times of its own, which
// can be several or none.
Singleton {
    id: root

    // What an event can be given, in minutes before its start; -1 is no reminder.
    readonly property var choices: [-1, 0, 5, 10, 15, 30, 60, 120]
    // False until the saved choices have been read, so that an event told to
    // stay quiet is not announced in the moment before.
    property bool ready: false

    // A saved choice as a list of minutes. It may be written as one number, as
    // a list of them, or as -1 or an empty list for no reminder. (A list read
    // back from the file is array-like but not an Array, hence the copy.)
    function list(value) {
        const all = typeof value === "number" ? [value] : Array.from(value ?? []);
        return all.filter(each => typeof each === "number" && each >= 0).sort((a, b) => a - b);
    }

    // The minutes before its start at which an event is announced; none for never.
    function leads(event) {
        const own = saved.events[event.series];
        return list(own === undefined ? saved.minutes : own);
    }

    // Gives an event its own reminder times. A plain choice replaces what it
    // had; with more, the choice is added, or taken away if it was there. An
    // event that repeats takes them for every occurrence.
    function choose(event, minutes, more) {
        const had = leads(event);
        const own = minutes < 0 ? [] : !more ? [minutes] : had.includes(minutes) ? had.filter(each => each !== minutes) : list([...had, minutes]);
        const events = Object.assign({}, saved.events);
        if (String(own) === String(list(saved.minutes)))
            delete events[event.series];
        else
            events[event.series] = own;
        saved.events = events;
        // A time that has already passed is not announced late: for this
        // occurrence the choice counts from here on.
        const now = Date.now();
        const sent = Array.from(kept.sent);
        for (const each of own)
            if (event.start - each * 60000 <= now && !sent.includes(event.id + "@" + each))
                sent.push(event.id + "@" + each);
        kept.sent = sent.slice(-400);
    }

    // Announces what has come due: from a reminder's time until the event
    // starts, so one missed while the shell was not running comes late rather
    // than not at all. A reminder set for the start itself gets a minute.
    // Several that are due together make one announcement.
    function check() {
        if (!ready)
            return;
        const now = Date.now();
        const sent = Array.from(kept.sent);
        let announced = false;
        for (const event of Calendar.events) {
            if (event.allDay)
                continue;
            const due = leads(event).filter(minutes => {
                const at = event.start - minutes * 60000;
                return now >= at && now < Math.max(event.start, at + 60000) && !sent.includes(event.id + "@" + minutes);
            });
            if (due.length === 0)
                continue;
            announce(event);
            for (const minutes of due)
                sent.push(event.id + "@" + minutes);
            announced = true;
        }
        if (announced)
            kept.sent = sent.slice(-400);
    }

    // The body of a notification is read as markup.
    function plain(text) {
        return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    }

    // How long until a moment, in words.
    function until(when) {
        const minutes = Math.round((when - Date.now()) / 60000);
        if (minutes < 1)
            return "Starting now";
        if (minutes < 60)
            return "In " + minutes + " min";
        return "In " + Math.floor(minutes / 60) + " h" + (minutes % 60 ? " " + minutes % 60 + " min" : "");
    }

    // The event's title, and under it how long until it starts, when and where.
    // The shell is the notification daemon, so this comes back to it as any
    // other notification would; the hint names the event, for a click on it.
    function announce(event) {
        const where = event.location.replace(/\s*\n\s*/g, ", ");
        const line = until(event.start) + " · " + Qt.formatTime(new Date(event.start), "HH:mm") + (where ? " · " + where : "");
        Quickshell.execDetached(["/usr/bin/notify-send", "--app-name=Calendar", "--expire-time=15000", "--hint=string:x-workbench-event:" + event.id, "--", event.title, plain(line)]);
    }

    Timer {
        interval: 20000
        running: true
        repeat: true
        onTriggered: root.check()
    }

    Connections {
        target: Calendar

        function onEventsChanged() {
            root.check();
        }
    }

    // The choices, kept beside the calendar list and out of the repository:
    // {"minutes": 30, "events": {"<event's UID>": [10, 60]}}.
    FileView {
        path: Quickshell.env("WORKBENCH_REMINDERS") || Quickshell.env("HOME") + "/.config/workbench/reminders.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoaded: {
            root.ready = true;
            root.check();
        }
        // No file yet: the defaults stand, and are written out.
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
            root.ready = true;
            root.check();
        }

        JsonAdapter {
            id: saved

            property var minutes: 30
            property var events: ({})
        }
    }

    // Which reminders have been sent, as "occurrence@minutes". This survives a
    // reload of the shell's own files, so a reload does not send them again.
    PersistentProperties {
        id: kept

        property list<string> sent: []

        reloadableId: "reminders"
    }
}
