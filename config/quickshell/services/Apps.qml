pragma Singleton

import QtQuick
import Quickshell

// The applications the launcher offers, and how one is opened.
Singleton {
    id: root

    // What an application that wants a terminal is run in.
    readonly property string terminal: Quickshell.env("TERMINAL") || "ghostty"
    // Every application with a place in a menu, by name. Each row is plain
    // facts, good for as long as it is kept: the desktop entries themselves
    // come and go as the system reads them again, which it does often.
    property var all: []
    // What `all` was made from, to tell a change from a reading-again.
    property string made: ""
    // Icons already looked for, by name.
    property var icons: ({})

    function icon(name) {
        if (name.startsWith("/"))
            return "file://" + name;
        if (icons[name] === undefined)
            icons[name] = Quickshell.iconPath(name, true);
        return icons[name];
    }

    // Reads the applications, and makes the rows again if any has changed.
    // A row carries the texts it is found by, folded once.
    function read() {
        const facts = [];
        for (const entry of DesktopEntries.applications.values) {
            if (!entry.noDisplay)
                facts.push([entry.id, entry.name, entry.genericName, entry.comment, entry.icon, Array.from(entry.keywords), Array.from(entry.command), entry.workingDirectory, entry.runInTerminal]);
        }
        const now = JSON.stringify(facts);
        if (now === made)
            return;
        made = now;
        icons = {};
        all = facts.map(([id, name, generic, comment, icon, keywords, command, directory, terminal]) => {
            const fields = [
                {
                    text: Fuzzy.fold(name),
                    weight: 1,
                    loose: true
                },
                {
                    text: Fuzzy.fold(generic),
                    weight: 0.8,
                    loose: true
                },
                {
                    text: Fuzzy.fold((command[0] ?? "").split("/").pop()),
                    weight: 0.7,
                    loose: false
                },
                {
                    text: Fuzzy.fold(comment),
                    weight: 0.45,
                    loose: false
                }
            ];
            for (const keyword of keywords)
                fields.push({
                    text: Fuzzy.fold(keyword),
                    weight: 0.7,
                    loose: false
                });
            return {
                key: id,
                title: name,
                detail: (generic || comment) === name ? "" : generic || comment,
                icon: root.icon(icon),
                command: command,
                directory: directory,
                terminal: terminal,
                fields: fields.filter(field => field.text !== "")
            };
        }).sort((a, b) => a.title.localeCompare(b.title));
    }

    // What matches a query, best first, with a little in favour of what is
    // opened often. With nothing typed: everything, the most opened first.
    function search(query) {
        const words = Fuzzy.words(query);
        if (words.length === 0)
            return all.slice().sort((a, b) => Uses.count(b.key) - Uses.count(a.key) || a.title.localeCompare(b.title));
        const found = [];
        for (const app of all) {
            const score = Fuzzy.match(words, app.fields);
            if (score > 0)
                found.push({
                    row: app,
                    score: score + Math.min(80, 16 * Math.log2(1 + Uses.count(app.key)))
                });
        }
        return Fuzzy.best(found);
    }

    // One word of a shell command.
    function quote(word) {
        return "'" + word.replace(/'/g, "'\\''") + "'";
    }

    // A string as Lua writes one, which is what the compositor is told in.
    function lua(text) {
        return '"' + text.replace(/\\/g, "\\\\").replace(/"/g, '\\"').replace(/\n/g, "\\n") + '"';
    }

    // Opens an application the way a keybind would, through the compositor: it
    // starts in the session's environment, not the shell's, and outlives it.
    function launch(app) {
        Uses.opened(app.key);
        const command = (app.terminal ? [terminal, "-e"] : []).concat(app.command).map(quote).join(" ");
        const line = app.directory ? "cd " + quote(app.directory) + " && " + command : command;
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.exec_cmd(" + lua(line) + ")"]);
    }

    Component.onCompleted: read()

    // The list is read again in a burst of small changes: wait for the end of
    // it, unless there is nothing to show yet.
    Connections {
        target: DesktopEntries

        function onApplicationsChanged() {
            if (root.all.length === 0)
                root.read();
            else
                settle.restart();
        }
    }

    Timer {
        id: settle

        interval: 200
        onTriggered: root.read()
    }
}
