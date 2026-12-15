import QtQuick
import qs.services

// The symbol picker: type a name to narrow the list, Return to copy.
Picker {
    implicitWidth: 480
    glyph: "\u{f03c9}"
    hint: "Search symbols"
    verb: "COPY"
    none: "No symbol matches."
    labels: true
    shown: 9
    rowHeight: 40
    search: query => Symbols.search(query)
    onChosen: row => {
        Shell.menu = "";
        Symbols.copy(row);
    }
}
