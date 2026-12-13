pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The world clock's cities. QML cannot resolve timezones, so a helper reports each
// city's current UTC offset and the clocks tick locally against it; it is asked
// again every few minutes to catch daylight saving changes.
Singleton {
    id: root

    property var zones: []
    property var results: []
    property string query: ""
    property string asked: ""

    readonly property string helper: Quickshell.shellDir + "/scripts/world-clock.py"

    function refresh() {
        state.running = true;
    }

    function add(zone, label) {
        edit.exec([helper, "add", zone, label]);
    }

    function remove(key) {
        edit.exec([helper, "remove", key]);
    }

    function search(text) {
        query = text.trim();
        if (query === "") {
            results = [];
            return;
        }
        if (finder.running)
            return;
        asked = query;
        finder.exec([helper, "search", query]);
    }

    Process {
        id: state

        command: [root.helper, "state"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.zones = JSON.parse(text).zones;
                } catch (error) {}
            }
        }
    }

    Process {
        id: edit

        onExited: {
            root.refresh();
            root.search(root.query);
        }
    }

    Process {
        id: finder

        // A query typed while this one ran is asked next.
        onExited: {
            if (root.query !== root.asked)
                root.search(root.query);
        }

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.results = root.query === "" ? [] : JSON.parse(text);
                } catch (error) {
                    root.results = [];
                }
            }
        }
    }

    Timer {
        interval: 300000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
}
