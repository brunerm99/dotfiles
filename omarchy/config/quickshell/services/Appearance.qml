pragma Singleton

import Quickshell
import Quickshell.Io
import qs

Singleton {
    function toggle() {
        if (!apply.running)
            apply.exec(["env", "OMARCHY_THEME_SKIP_BACKGROUND=1", "omarchy", "theme", "set", Theme.dark ? "workbench-light" : "workbench-dark"]);
    }

    Process {
        id: apply
        onExited: Theme.reload()
    }
}
