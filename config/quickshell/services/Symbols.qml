pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The symbols the picker offers: the list kept beside the script it replaces,
// a `symbol,name,category` to each line under a line of headings.
Singleton {
    id: root

    property var all: []

    // The fields of one line, any of which may be quoted to hold a comma.
    function fields(line) {
        const found = [];
        let field = "";
        let quoted = false;
        for (let at = 0; at < line.length; at++) {
            const letter = line[at];
            if (quoted) {
                if (letter !== '"') {
                    field += letter;
                } else if (line[at + 1] === '"') {
                    field += letter;
                    at++;
                } else {
                    quoted = false;
                }
            } else if (letter === '"' && field === "") {
                quoted = true;
            } else if (letter === ",") {
                found.push(field.trim());
                field = "";
            } else {
                field += letter;
            }
        }
        found.push(field.trim());
        return found;
    }

    // Rows for the picker, with the texts each is found by folded once. A
    // symbol is also found by itself.
    function read(text) {
        const rows = [];
        for (const line of text.split(/\r?\n/).slice(1)) {
            const [symbol, name, category] = fields(line);
            if (!symbol)
                continue;
            const group = (category ?? "").replace(/_/g, " ");
            rows.push({
                key: symbol,
                symbol: symbol,
                title: name ?? "",
                detail: group,
                fields: [
                    {
                        text: Fuzzy.fold(name ?? ""),
                        weight: 1,
                        loose: true
                    },
                    {
                        text: Fuzzy.fold(group),
                        weight: 0.5,
                        loose: false
                    },
                    {
                        text: Fuzzy.fold(symbol),
                        weight: 1,
                        loose: false
                    }
                ].filter(field => field.text !== "")
            });
        }
        all = rows;
    }

    // What matches a query, best first, with a little in favour of what is
    // picked often. With nothing typed: the symbols picked most, then every
    // one in the order of the list, under its category.
    function search(query) {
        const words = Fuzzy.words(query);
        if (words.length > 0) {
            const found = [];
            for (const row of all) {
                const score = Fuzzy.match(words, row.fields);
                if (score > 0)
                    found.push({
                        row: row,
                        score: score + Math.min(80, 16 * Math.log2(1 + Uses.picks(row.symbol)))
                    });
            }
            return Fuzzy.best(found);
        }
        const rows = [];
        const used = all.filter((row, at) => Uses.picks(row.symbol) > 0 && all.findIndex(other => other.symbol === row.symbol) === at);
        used.sort((a, b) => Uses.picks(b.symbol) - Uses.picks(a.symbol) || all.indexOf(a) - all.indexOf(b));
        if (used.length > 0)
            rows.push({
                header: "Most used"
            }, ...used.slice(0, 12));
        let group = null;
        for (const row of all) {
            if (row.detail !== group) {
                group = row.detail;
                rows.push({
                    header: group || "Other"
                });
            }
            rows.push(row);
        }
        return rows;
    }

    function copy(row) {
        Uses.picked(row.symbol);
        Quickshell.execDetached(["wl-copy", "--", row.symbol]);
    }

    FileView {
        path: Quickshell.env("WORKBENCH_SYMBOLS") || Quickshell.env("HOME") + "/documents/sym/symbols.csv"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.read(text())
    }
}
