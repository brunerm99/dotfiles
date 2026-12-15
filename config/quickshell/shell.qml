//@ pragma UseQApplication

import QtQuick
import Quickshell
import qs.frame
import qs.menus
import qs.services

// The Workbench shell: a sidebar and screen frame per monitor, and the keyboard
// menus that show over them.
ShellRoot {
    // Event reminders run from the start, not from the first look at the
    // calendar. What the launcher lists, and how often each has been opened,
    // is read before it is first asked for. The clipboard's history is kept
    // from the start, or there would be none to show.
    Component.onCompleted: {
        Reminders.check();
        Apps.read();
        Uses.count("");
        Clips.watch();
    }

    Variants {
        model: Quickshell.screens

        Frame {}
    }

    Menus {}
}
