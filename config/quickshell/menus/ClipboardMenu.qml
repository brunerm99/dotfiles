pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import Quickshell.Widgets
import qs
import qs.components
import qs.popouts
import qs.services

// The clipboard's history: type to narrow it, Return to copy an entry again,
// Shift with Delete to let one go. A picture that is chosen shows beside the
// list, and so does code, set as code and in colour.
Item {
    id: root

    // The width the card is placed by. The list keeps it, and stays where it
    // is while the place beside it opens out to the right.
    readonly property real steadyWidth: picker.implicitWidth
    readonly property var row: picker.current >= 0 ? (picker.rows[picker.current] ?? null) : null
    // What the chosen row has to show beside the list: "image", "code", or
    // "" for nothing.
    readonly property string beside: row === null ? "" : row.kind === "image" ? "image" : row.listing ? "code" : ""
    // The row showing there, which stays while its place closes.
    property var shown: null
    readonly property bool pictured: shown !== null && shown.kind === "image"
    // The code showing, as it was kept: its words marked by kind.
    property string listing: ""
    // Where a row that was let go lay, for the choice to stay there.
    property int stay: -1

    // What the screen leaves beside the card, and so the most that a picture
    // gets, and that code gets, which wants more.
    readonly property real room: ((Window.width || 1920) - Theme.barWidth - Theme.border - steadyWidth - 24) / 2 - 41
    readonly property int most: Math.max(180, Math.min(340, room))
    readonly property int broad: Math.max(260, Math.min(540, room))
    readonly property int across: pictured ? most : broad
    readonly property int tallest: 372
    // A picture is made to fit, and never made larger than it is. One whose
    // size is not known is fitted into a place of a likely shape.
    readonly property size fit: {
        const wide = pictured ? shown.width : 0;
        const tall = pictured ? shown.height : 0;
        if (wide <= 0 || tall <= 0)
            return Qt.size(most, 240);
        const by = Math.min(1, most / wide, tallest / tall);
        return Qt.size(Math.max(24, Math.round(wide * by)), Math.max(24, Math.round(tall * by)));
    }

    implicitWidth: picker.implicitWidth + side.width
    implicitHeight: Math.max(picker.implicitHeight, beside === "" ? 0 : (pictured ? fit.height : page.height) + 28)

    // Asked of the row itself: `beside` may not have caught up with it yet.
    onRowChanged: {
        if (row !== null && (row.kind === "image" || row.listing))
            shown = row;
    }
    Component.onCompleted: Clips.refresh()

    // A listing in the shell's colours: keywords, strings, numbers and
    // comments each in their own, and the names of things made in bold.
    function coloured(marked) {
        const inks = {
            k: "color:" + Theme.accent,
            s: "color:" + Theme.good,
            n: "color:" + Theme.warning,
            b: "color:" + Theme.warning,
            c: "color:" + Theme.muted + ";font-style:italic",
            f: "font-weight:600",
            d: "color:" + Theme.critical
        };
        const body = marked.replace(/<span class="(\w)">/g, (all, kind) => '<span style="' + (inks[kind] ?? "") + '">');
        return '<pre style="margin:0;font-family:\'' + Theme.mono + '\';font-size:12px">' + body + "</pre>";
    }

    Picker {
        id: picker

        glyph: "\u{f014c}"
        hint: "Search clipboard"
        verb: "COPY"
        none: "Nothing copied matches."
        titleShare: 0.78
        search: query => Clips.search(query)
        onChosen: row => {
            Shell.menu = "";
            Clips.copy(row);
        }
        onDropped: row => {
            root.stay = picker.current;
            Clips.forget(row);
        }
    }

    // After the picker has made its own choice among the rows that are left.
    Connections {
        target: picker

        function onRowsChanged() {
            if (root.stay < 0)
                return;
            const at = Math.min(root.stay, picker.rows.length - 1);
            root.stay = -1;
            picker.choose(at);
        }
    }

    FileView {
        path: root.shown !== null && root.shown.kind === "text" ? root.shown.listing : ""
        printErrors: false
        onLoaded: root.listing = text()
        onLoadFailed: root.listing = ""
    }

    Item {
        id: side

        x: picker.width
        width: root.beside === "" ? 0 : root.across + 25
        height: root.height
        clip: true

        Behavior on width {
            Anim {
                duration: Theme.effectsDuration
                easing.bezierCurve: Theme.effects
            }
        }

        Rectangle {
            x: 12
            width: 1
            height: parent.height
            color: Theme.outline
        }

        Item {
            x: 25
            width: root.across
            height: parent.height

            ClippingRectangle {
                id: frame

                visible: root.pictured
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.max(0, Math.round((parent.height - height - 28) / 2))
                width: root.fit.width
                height: root.fit.height
                radius: 10
                color: Theme.raised

                Image {
                    anchors.fill: parent
                    asynchronous: true
                    fillMode: Image.PreserveAspectFit
                    sourceSize: Qt.size(root.most * 2, root.tallest * 2)
                    source: root.pictured ? "file://" + root.shown.path : ""
                }
            }

            // Code from its first line, for as many whole lines as there is
            // room for; a long line runs off the edge.
            Rectangle {
                id: page

                // How many lines the listing has, how tall each is set, and
                // how many of them show.
                readonly property int lines: root.listing.split("\n").length
                readonly property real pitch: code.implicitHeight / lines
                readonly property int fitted: Math.max(1, Math.min(lines, Math.floor((root.tallest - 24) / Math.max(1, pitch))))

                visible: !root.pictured
                width: parent.width
                height: Math.ceil(fitted * pitch) + 24
                radius: 10
                color: Theme.raised

                Item {
                    x: 12
                    y: 12
                    width: parent.width - 24
                    height: parent.height - 24
                    clip: true

                    Text {
                        id: code

                        textFormat: Text.RichText
                        text: root.coloured(root.listing)
                        color: Theme.foreground
                        font.family: Theme.mono
                        font.pixelSize: 12
                    }
                }
            }

            Caption {
                anchors.top: root.pictured ? frame.bottom : page.bottom
                anchors.topMargin: 12
                anchors.horizontalCenter: parent.horizontalCenter
                text: {
                    if (root.shown === null)
                        return "";
                    if (root.pictured)
                        return (root.shown.mime.split("/")[1] ?? "").replace("+xml", "").toUpperCase() + " · " + root.shown.weight.toUpperCase();
                    return (root.shown.language || "Code").toUpperCase() + " · " + root.shown.lines + (root.shown.lines === 1 ? " LINE" : " LINES");
                }
            }
        }
    }
}
