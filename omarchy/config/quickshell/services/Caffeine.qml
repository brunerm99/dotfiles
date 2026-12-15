pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Share Omarchy's stay-awake flag with Super+Ctrl+I and the settings menu.
Singleton {
    id: root

    property bool on: false
    property int lockSeconds: 300
    property int saverSeconds: 150

    function toggle() {
        action.exec(["omarchy", "shell", "idle", "toggle"]);
    }

    function refresh() {
        probe.running = true;
    }

    function setTimeout(key, seconds) {
        if (action.running || !["lock", "screensaver"].includes(key))
            return;
        action.exec(["bash", "-c", 'source "$OMARCHY_PATH/bin/omarchy-shell-config"; commit \'.idle[$key] = $seconds\' --arg key "$1" --argjson seconds "$2"', "idle", key, String(seconds)]);
    }

    // The two shells start concurrently at login. Wait for Omarchy to have
    // read the user's persistent stay-awake flag before trusting the answer.
    Timer {
        id: retry
        interval: 1500
        onTriggered: root.refresh()
    }

    Process {
        id: probe
        command: ["omarchy", "shell", "idle", "status"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const state = text.startsWith("{") ? JSON.parse(text) : null;
                if (!state?.stayAwakeStateLoaded) {
                    retry.restart();
                    return;
                }
                root.on = state.stayAwake;
                root.lockSeconds = state.lock;
                root.saverSeconds = state.screensaver;
            }
        }
    }

    Process {
        id: action
        onExited: root.refresh()
    }

    FileView {
        path: Quickshell.env("HOME") + "/.local/state/omarchy/indicators"
        watchChanges: true
        printErrors: false
        onFileChanged: retry.restart()
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/omarchy/shell.json"
        watchChanges: true
        printErrors: false
        onFileChanged: retry.restart()
    }
}
