//@ pragma UseQApplication

import QtQuick
import Quickshell
import qs.frame
import qs.services

// Omarchy keeps the launcher, clipboard, lock screen, OSD and notification bus.
ShellRoot {
    Component.onCompleted: Reminders.check()

    Variants {
        model: Shell.visible ? Quickshell.screens : []
        Frame {}
    }
}
