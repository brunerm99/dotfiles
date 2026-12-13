//@ pragma UseQApplication

import Quickshell
import qs.frame

// The Workbench shell: a sidebar and screen frame per monitor.
ShellRoot {
    Variants {
        model: Quickshell.screens

        Frame {}
    }
}
