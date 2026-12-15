pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Commands from outside, for keybinds: `qs ipc call shell toggle time`,
// `qs ipc call shell menu launcher`.
Singleton {
    id: root

    // The keyboard menus, which show over the screen one at a time.
    readonly property var menus: ["launcher", "power", "symbols", "clipboard"]
    // The one showing, or "" for none.
    property string menu: ""

    signal popout(string name)
    // Opens a popout and keeps it open, where a toggle might close it.
    signal show(string name)
    signal dismiss

    IpcHandler {
        target: "shell"

        function toggle(name: string): void {
            root.popout(name);
        }

        // Shows a keyboard menu, or puts it away if it is the one showing.
        function menu(name: string): void {
            if (root.menus.includes(name))
                root.menu = root.menu === name ? "" : name;
        }

        function close(): void {
            root.menu = "";
            root.dismiss();
        }
    }
}
