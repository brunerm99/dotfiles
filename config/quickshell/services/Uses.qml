pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// What the menus have been used for, so that each can lead with the familiar:
// how often every application has been opened and every symbol picked.
Singleton {
    id: root

    function count(id) {
        return saved.apps[id] ?? 0;
    }

    function opened(id) {
        const apps = Object.assign({}, saved.apps);
        apps[id] = (apps[id] ?? 0) + 1;
        saved.apps = apps;
    }

    function picks(symbol) {
        return saved.symbols[symbol] ?? 0;
    }

    function picked(symbol) {
        const symbols = Object.assign({}, saved.symbols);
        symbols[symbol] = (symbols[symbol] ?? 0) + 1;
        saved.symbols = symbols;
    }

    // The launcher this replaces kept count as well, in lines of a count and
    // the path of a desktop file, whose name is the application's.
    function inherit(text) {
        const apps = {};
        for (const line of text.split("\n")) {
            const found = line.match(/^(\d+) .*\/([^\/]+)\.desktop$/);
            if (found)
                apps[found[2]] = (apps[found[2]] ?? 0) + Number(found[1]);
        }
        saved.apps = apps;
    }

    // Kept with the shell's own state, not with its configuration.
    FileView {
        path: Quickshell.statePath("menus.json")
        printErrors: false
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                fresh.active = true;
        }

        JsonAdapter {
            id: saved

            property var apps: ({})
            property var symbols: ({})
        }
    }

    // Nothing kept yet: start from what the old launcher counted.
    LazyLoader {
        id: fresh

        FileView {
            path: Quickshell.env("HOME") + "/.cache/wofi-drun"
            printErrors: false
            onLoaded: root.inherit(text())
        }
    }
}
