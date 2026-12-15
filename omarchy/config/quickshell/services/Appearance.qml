pragma Singleton

import Quickshell
import Quickshell.Io

// The display panel controls the desktop, independently of the sidebar palette.
Singleton {
    id: root

    property bool dark: false

    function toggle() {
        if (!apply.running && !mode.running)
            apply.exec(["env", "OMARCHY_THEME_SKIP_BACKGROUND=1", "omarchy", "theme", "set", dark ? "workbench-light" : "workbench-dark"]);
    }

    Process {
        id: mode
        command: ["omarchy", "theme", "color", "mode"]
        running: true
        stdout: SplitParser {
            onRead: line => root.dark = line.trim() === "dark"
        }
    }

    FileView {
        path: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme.generation"
        watchChanges: true
        onFileChanged: mode.running = true
    }

    Process {
        id: apply
        onExited: mode.running = true
    }
}
