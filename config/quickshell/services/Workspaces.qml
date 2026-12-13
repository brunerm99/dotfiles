pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Workspace state from the Workbench watcher, which also tracks the workspaces
// that changed while out of view ("dirty").
Singleton {
    id: root

    property int active: 0
    property var list: []
    property var dirty: []
    // Whether the focused window sits in a group or a stacked workspace to cycle through.
    property bool nav: false

    readonly property string scripts: Quickshell.env("HOME") + "/.config/waybar/scripts"

    function focus(id) {
        Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.focus({ workspace = ${id} })`]);
    }

    function cycle(direction) {
        Quickshell.execDetached(["hyprctl", "dispatch", `function() workbench.cycleStackOrGroup("${direction}") end`]);
    }

    function refresh() {
        navProbe.running = true;
    }

    Process {
        id: watcher

        command: [root.scripts + "/workspace-watch.py", "--stream"]
        running: true
        onExited: restart.start()

        stdout: SplitParser {
            onRead: line => {
                try {
                    const state = JSON.parse(line);
                    root.active = state.active ?? 0;
                    root.list = state.workspaces ?? [];
                    root.dirty = state.dirty ?? [];
                } catch (error) {}
                root.refresh();
            }
        }
    }

    Timer {
        id: restart

        interval: 2000
        onTriggered: watcher.running = true
    }

    Process {
        id: navProbe

        command: [root.scripts + "/group-button.py", "next"]

        stdout: StdioCollector {
            onStreamFinished: root.nav = text.length > 0 && !text.includes("hidden")
        }
    }

    IpcHandler {
        target: "workspaces"

        function refresh(): void {
            root.refresh();
        }
    }
}
