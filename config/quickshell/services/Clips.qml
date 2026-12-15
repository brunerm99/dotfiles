pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The clipboard's history, for the clipboard menu: what has been copied, text
// and pictures, newest first. `scripts/clipboard-store.py` keeps it, run at
// every change to the clipboard for as long as the shell is up, and says which
// of the text is code.
Singleton {
    id: root

    readonly property string keeper: Quickshell.shellDir + "/scripts/clipboard-store.py"
    // Kept with the user's own state, not with the shell's configuration.
    readonly property string home: Quickshell.env("WORKBENCH_CLIPBOARD") || (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/workbench/clipboard"
    property var all: []

    // Asking for this is what starts the history being kept.
    function watch() {
    }

    // Reads the list again, which a change to it also does.
    function refresh() {
        index.reload();
    }

    // Rows for the menu, with the text each is found by folded once.
    function read(text) {
        let entries = [];
        try {
            entries = JSON.parse(text);
        } catch (error) {
            return;
        }
        const rows = [];
        for (const entry of entries) {
            const path = home + "/" + entry.file;
            if (entry.kind === "image") {
                const sized = entry.width > 0 && entry.height > 0;
                rows.push({
                    key: entry.id,
                    kind: "image",
                    mime: entry.mime,
                    path: path,
                    thumb: "file://" + path,
                    width: entry.width ?? 0,
                    height: entry.height ?? 0,
                    weight: weight(entry.bytes),
                    title: sized ? "Image, " + entry.width + " × " + entry.height : "Image",
                    note: weight(entry.bytes),
                    at: entry.at,
                    folded: "image picture " + entry.mime
                });
            } else {
                const shown = (entry.text ?? "").replace(/\s+/g, " ").trim();
                // Text that read as code when it was copied has a listing,
                // and the language it was taken for, if one was.
                const code = entry.listing !== undefined;
                rows.push({
                    key: entry.id,
                    kind: "text",
                    mime: entry.mime,
                    path: path,
                    listing: code ? home + "/" + entry.listing : "",
                    language: entry.language ?? "",
                    lines: entry.lines ?? 1,
                    glyph: code ? "\u{f0174}" : /^https?:\/\/\S+$/.test(shown) ? "\u{f0339}" : "\u{f09a8}",
                    title: shown.slice(0, 240),
                    note: code ? entry.language || "Code" : entry.lines > 1 ? entry.lines + " lines" : "",
                    at: entry.at,
                    folded: Fuzzy.fold(shown) + (code ? " code " + Fuzzy.fold(entry.language ?? "") : "")
                });
            }
        }
        all = rows;
    }

    function weight(bytes) {
        if (bytes >= 1048576)
            return (bytes / 1048576).toFixed(1) + " MB";
        return Math.max(1, Math.round(bytes / 1024)) + " kB";
    }

    // How long ago, in a word or two.
    function age(at) {
        const past = Date.now() / 1000 - at;
        if (past < 60)
            return "now";
        if (past < 3600)
            return Math.floor(past / 60) + " min";
        if (past < 86400)
            return Math.floor(past / 3600) + " h";
        if (past < 172800)
            return "yesterday";
        return Math.floor(past / 86400) + " days";
    }

    // What holds every word of a query, newest first as the history is. The
    // words are taken as they stand: letters scattered through a long text
    // would be found in most of them.
    function search(query) {
        const words = Fuzzy.words(query);
        const rows = [];
        for (const row of all) {
            if (!words.every(word => row.folded.includes(word)))
                continue;
            rows.push(Object.assign({
                detail: (row.note ? row.note + " · " : "") + age(row.at)
            }, row));
        }
        return rows;
    }

    // Puts an entry back on the clipboard, as the kind of thing it was. The
    // watcher sees that as a copy, which brings the entry to the top.
    function copy(row) {
        Quickshell.execDetached(["sh", "-c", 'exec wl-copy --type "$1" < "$2"', "sh", row.mime, row.path]);
    }

    function forget(row) {
        Quickshell.execDetached([keeper, "forget", row.key]);
    }

    function clear() {
        Quickshell.execDetached([keeper, "clear"]);
    }

    FileView {
        id: index

        path: root.home + "/index.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.read(text())
        onLoadFailed: root.all = []
    }

    Process {
        id: watcher

        command: ["wl-paste", "--watch", root.keeper]
        running: true
        onExited: again.restart()
    }

    // The watcher goes when the compositor's clipboard does; it is tried again.
    Timer {
        id: again

        interval: 5000
        onTriggered: watcher.running = true
    }

    IpcHandler {
        target: "clipboard"

        function clear(): void {
            root.clear();
        }
    }
}
