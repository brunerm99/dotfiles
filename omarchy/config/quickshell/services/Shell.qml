pragma Singleton

import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool visible: true
    readonly property string python: Quickshell.env("HOME") + "/.local/share/workbench-sidebar/bin/python"

    signal popout(string name)
    signal show(string name)
    signal dismiss

    IpcHandler {
        target: "shell"

        function ping(): string {
            return "ok";
        }

        function toggle(name: string): void {
            if (!root.visible)
                root.visible = true;
            root.popout(name);
        }

        function toggleBar(): void {
            root.visible = !root.visible;
        }

        function close(): void {
            root.dismiss();
        }
    }
}
