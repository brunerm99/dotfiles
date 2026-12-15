import QtQuick
import qs.services

// The application launcher: type to narrow the list, Return to open.
Picker {
    glyph: "\u{f0349}"
    hint: "Search applications"
    verb: "OPEN"
    none: "No application matches."
    search: query => Apps.search(query)
    onChosen: row => {
        Shell.menu = "";
        Apps.launch(row);
    }
}
