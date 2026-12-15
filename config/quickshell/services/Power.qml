pragma Singleton

import QtQuick
import Quickshell

// What the power menu offers, doing what the script it replaces did. Lock
// comes first: the menu opens on its first entry, so Enter alone only locks.
Singleton {
    readonly property var actions: [
        {
            name: "Lock",
            glyph: "\u{f0341}",
            command: ["hyprlock"]
        },
        {
            name: "Shutdown",
            glyph: "\u{f0425}",
            command: ["shutdown", "now"]
        },
        {
            name: "Reboot",
            glyph: "\u{f0709}",
            command: ["reboot"]
        },
        {
            name: "Suspend",
            glyph: "\u{f0904}",
            command: ["sh", "-c", "hyprlock & systemctl suspend"]
        }
    ]

    function run(action) {
        Quickshell.execDetached(action.command);
    }
}
