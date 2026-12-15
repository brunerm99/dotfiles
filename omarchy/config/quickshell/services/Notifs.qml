pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Omarchy owns the notification bus and actions. Read its snapshots for the
// sidebar, so DND, shortcuts, application actions and history all stay in sync.
Singleton {
    id: root

    readonly property string directory: Quickshell.env("HOME") + "/.local/state/omarchy/notifications/"
    property bool dnd: false
    property var live: []
    property var history: []
    readonly property int count: live.length
    readonly property var entries: live.concat(history).sort((a, b) => b.ts - a.ts)

    function read(data, fallback) {
        try {
            return JSON.parse(data);
        } catch (error) {
            return fallback;
        }
    }

    function rows(data) {
        const list = read(data, []);
        return Array.isArray(list) ? list.slice(0, 100).filter(row => row && Number.isFinite(row.ts)) : [];
    }

    function toggleDnd() {
        Quickshell.execDetached(["omarchy", "toggle", "notification-silencing"]);
    }

    function clear() {
        Quickshell.execDetached(["omarchy", "shell", "notifications", "dismissAll"]);
    }

    FileView {
        path: root.directory + "quiet.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.dnd = root.read(text(), {})?.dnd === true
    }

    FileView {
        path: root.directory + "live.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.live = root.rows(text())
    }

    FileView {
        path: root.directory + "history.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.history = root.rows(text())
    }
}
