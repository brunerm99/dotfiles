pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Commands from outside, for keybinds: `qs ipc call shell toggle time`.
Singleton {
    id: root

    signal popout(string name)
    signal dismiss

    IpcHandler {
        target: "shell"

        function toggle(name: string): void {
            root.popout(name);
        }

        function close(): void {
            root.dismiss();
        }
    }
}
