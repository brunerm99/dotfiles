pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// What happens when the desk is left alone: after how long, and whether the
// screen then locks and turns off. hypridle does the waiting. Its config takes
// the figures from a file written here, and it is restarted to read them.
Singleton {
    id: root

    // The waits on offer, in minutes.
    readonly property var choices: [5, 10, 15, 30, 60, 120]
    // The screens go dark this many seconds after the lock, so that the lock
    // screen is seen to come up.
    readonly property int grace: 30

    property int minutes: 10
    property bool lock: true
    property bool screenOff: true
    // With neither, being idle changes nothing.
    readonly property bool idles: lock || screenOff

    function setMinutes(value) {
        minutes = value;
        save();
    }

    function setLock(value) {
        lock = value;
        save();
    }

    function setScreenOff(value) {
        screenOff = value;
        save();
    }

    // hypridle.conf holds the defaults and the listeners; this only overrides
    // its variables. A listener is left out while its "no" variable is set.
    function save() {
        const after = minutes * 60;
        const lines = ["# Written by the Quickshell bar (services/Idle.qml) for hypr/hypridle.conf.", "# Change these from the coffee cup's popout.", "$idle_after = " + after, "$screen_off_after = " + (after + (lock ? grace : 0))];
        if (!lock)
            lines.push("$no_lock = 1");
        if (!screenOff)
            lines.push("$no_screen_off = 1");
        file.setText(lines.join("\n") + "\n");
        restart.restart();
    }

    function read(text) {
        const after = text.match(/^\$idle_after\s*=\s*(\d+)/m);
        if (after)
            minutes = Math.max(1, Math.round(Number(after[1]) / 60));
        lock = !/^\$no_lock\s*=/m.test(text);
        screenOff = !/^\$no_screen_off\s*=/m.test(text);
    }

    // Kept beside the shell's other choices, out of the repository. Until it
    // exists, the defaults above match the ones in hypridle.conf.
    FileView {
        id: file

        path: Quickshell.env("WORKBENCH_IDLE") || Quickshell.env("HOME") + "/.config/workbench/idle.conf"
        watchChanges: true
        printErrors: false
        blockWrites: true
        onFileChanged: reload()
        onLoaded: root.read(text())
    }

    // hypridle reads its config only when it starts. One restart for a run of
    // clicks; the old one must be gone before the new one starts, or the new
    // one cannot take its place on the session bus. It is started detached, to
    // outlive a restart of the shell.
    Timer {
        id: restart

        interval: 600
        onTriggered: Quickshell.execDetached(["sh", "-c", "exec 9>\"$XDG_RUNTIME_DIR/workbench-idle.lock\"; flock 9; pkill -x hypridle; for i in $(seq 50); do pgrep -x hypridle >/dev/null || break; sleep 0.1; done; exec hypridle 9>&-"])
    }
}
