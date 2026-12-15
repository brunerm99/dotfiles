pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// The shell is the notification daemon. A notification shows as a toast for a
// while, then waits in the list behind the bell until it is dismissed there.
Singleton {
    id: root

    // Every notification not yet dismissed, newest first.
    property var entries: []
    // The ones on screen now.
    readonly property var toasts: entries.filter(entry => entry.toast).slice(0, 5)
    readonly property int count: entries.length
    // Do not disturb: nothing pops up, except what is marked critical.
    property alias dnd: kept.dnd

    function hide(entry) {
        entry.toast = false;
    }

    function dismiss(entry) {
        entry.notification.dismiss();
    }

    function clear() {
        for (const entry of entries.slice())
            entry.notification.dismiss();
    }

    // What a click on a notification does: whatever its sender made the default.
    // Invoking an action also dismisses the notification, unless it is resident.
    // One of the shell's own event reminders opens its event in the calendar.
    function activate(entry) {
        const event = entry.notification.hints["x-workbench-event"];
        if (event) {
            Calendar.reveal(event);
            entry.notification.dismiss();
            return true;
        }
        const action = entry.notification.actions.find(each => each.identifier === "default");
        action?.invoke();
        return action !== undefined;
    }

    onDndChanged: {
        if (!dnd)
            return;
        for (const entry of entries)
            if (!entry.critical)
                entry.toast = false;
    }

    // Survives a reload of the shell's own files.
    PersistentProperties {
        id: kept

        property bool dnd: false

        reloadableId: "notifications"
    }

    NotificationServer {
        actionsSupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: notification => {
            notification.tracked = true;
            const entry = maker.createObject(root, {
                notification: notification
            });
            // One handed back after a reload has had its moment on screen.
            entry.toast = !notification.lastGeneration && (!root.dnd || entry.critical);
            root.entries = [entry, ...root.entries];
        }
    }

    Component {
        id: maker

        Entry {}
    }

    IpcHandler {
        target: "notifications"

        function clear(): void {
            root.clear();
        }

        function dnd(): void {
            root.dnd = !root.dnd;
        }
    }

    // One notification, with what the shell keeps about it.
    component Entry: QtObject {
        id: entry

        required property Notification notification
        // Showing as a toast. It is in the list behind the bell either way.
        property bool toast: false
        // The pointer is on its toast, which stops the clock.
        property bool held: false
        readonly property date time: new Date()
        readonly property bool critical: notification.urgency === NotificationUrgency.Critical
        // Seconds on screen. A sender may ask for a time, which arrives in
        // milliseconds and is held to between 2 and 15 seconds; otherwise it
        // goes by urgency, and critical ones stay.
        readonly property real seconds: notification.expireTimeout > 0 ? Math.max(2, Math.min(15, notification.expireTimeout / 1000)) : critical ? 0 : notification.urgency === NotificationUrgency.Low ? 5 : 8

        readonly property Timer clock: Timer {
            interval: entry.seconds * 1000
            running: entry.toast && !entry.held && entry.seconds > 0
            onTriggered: entry.toast = false
        }

        // Keeps the notification readable while its card animates away.
        readonly property RetainableLock lock: RetainableLock {
            object: entry.notification
            locked: true
        }

        readonly property Connections link: Connections {
            target: entry.notification

            function onClosed() {
                root.entries = root.entries.filter(each => each !== entry);
                entry.destroy(1000);
            }
        }
    }
}
