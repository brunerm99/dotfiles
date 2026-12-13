pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The coffee cup: a logind idle inhibitor held by a transient user unit.
Singleton {
    id: root

    property bool on: false

    function toggle() {
        toggler.running = true;
    }

    function refresh() {
        probe.running = true;
    }

    Process {
        id: probe

        command: ["systemctl", "--user", "--quiet", "is-active", "workbench-caffeine.service"]
        running: true
        onExited: code => root.on = code === 0
    }

    Process {
        id: toggler

        command: [Quickshell.env("HOME") + "/.config/waybar/scripts/caffeine.py", "toggle"]
        onExited: root.refresh()
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
}
