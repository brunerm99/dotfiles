pragma Singleton

import Quickshell

// Workbench light/dark mode for the system. The appearance script owns the
// switch; Theme.dark says which mode the system is in.
Singleton {
    function toggle() {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.config/waybar/scripts/appearance.py", "toggle"]);
    }
}
