pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Use the same Hyprland connection as the frame. Odell has shortcuts through
// workspace 22, and external monitors can bring higher workspace IDs with them.
Singleton {
    id: root

    readonly property int active: Hyprland.focusedWorkspace?.id ?? 0
    readonly property var list: Hyprland.workspaces.values.map(w => w.id).filter(id => id > 0).sort((a, b) => a - b)
    property var dirty: []

    readonly property bool grouped: (Hyprland.activeToplevel?.lastIpcObject.grouped?.length ?? 0) > 1
    readonly property bool stacked: (Hyprland.focusedWorkspace?.lastIpcObject.tiledLayout ?? "") === "monocle"
    readonly property bool nav: grouped || (stacked && Hyprland.focusedWorkspace.toplevels.values.filter(w => !w.lastIpcObject.floating).length > 1)

    function focus(id) {
        if (list.includes(id))
            Hyprland.dispatch(`hl.dsp.focus({ workspace = "${id}" })`);
    }

    function cycle(direction) {
        const next = direction === "next";
        const group = next ? "next" : "prev";
        const layout = next ? "cyclenext" : "cycleprev";
        if (!grouped) {
            if (stacked)
                Hyprland.dispatch(`hl.dsp.layout("${layout}")`);
        } else if (!stacked) {
            Hyprland.dispatch(`hl.dsp.group.${group}()`);
        } else {
            // A group counts as one tile in monocle. Wind it back at its
            // boundary and continue to the next tile in the same dispatch.
            Hyprland.dispatch(`function()
                local w = hl.get_active_window()
                local g = w and w.group
                if not g then return end
                local leaving = not w.floating and g.current_index == ${next ? "g.size" : "1"}
                hl.dispatch(hl.dsp.group.${group}())
                if leaving then
                    for _, other in ipairs(hl.get_workspace_windows(w.workspace)) do
                        if not other.floating and other.group ~= g then
                            hl.dispatch(hl.dsp.layout("${layout}"))
                            break
                        end
                    end
                end
            end`);
        }
    }

    function mark(id) {
        if (id > 0 && id !== active && !dirty.includes(id))
            dirty = dirty.concat(id);
    }

    onActiveChanged: dirty = dirty.filter(id => id !== active)
    onListChanged: dirty = dirty.filter(id => list.includes(id))

    Instantiator {
        model: Hyprland.toplevels

        delegate: Connections {
            required property var modelData
            target: modelData

            function onTitleChanged() { root.mark(modelData.workspace?.id); }
            function onUrgentChanged() {
                if (modelData.urgent)
                    root.mark(modelData.workspace?.id);
            }
        }
    }

    function refresh() {
        Hyprland.refreshWorkspaces();
        Hyprland.refreshToplevels();
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "openwindow" || event.name === "movewindow")
                root.mark(Number(event.data.split(",", 2)[1]));
            if (["configreloaded", "togglegroup", "moveintogroup", "moveoutofgroup", "changefloatingmode"].includes(event.name))
                Qt.callLater(root.refresh);
            if (["moveworkspacev2", "changeworkspaceid"].includes(event.name)) {
                Hyprland.refreshMonitors();
                Hyprland.refreshWorkspaces();
            }
        }
    }

    IpcHandler {
        target: "workspaces"

        function refresh(): void {
            root.refresh();
        }
    }
}
