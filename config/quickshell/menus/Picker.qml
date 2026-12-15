pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs
import qs.components
import qs.popouts
import qs.services

// A search field over the list of what matches it: the shape the launcher, the
// symbol picker and the clipboard menu share. A row has a title and a detail,
// with an application's icon, a symbol, a glyph or a small picture in front. A
// row with only a header is a heading, which the selection steps over.
Item {
    id: root

    // The glyph in the field, the words that stand in it while it is empty,
    // and what Return does with the chosen row.
    property string glyph
    property string hint
    property string verb
    // What to say when nothing matches.
    property string none
    // Details are short labels, set as small capitals.
    property bool labels: false
    // How much of a row its title may take when there is a detail beside it.
    property real titleShare: 0.62
    // Gives the rows for what has been typed.
    property var search: query => []
    // How many rows show at once.
    property int shown: 8
    property int rowHeight: 46

    readonly property int headingHeight: 28
    readonly property var rows: search(field.text)
    readonly property real fullHeight: rows.reduce((sum, row) => sum + (row.header === undefined ? rowHeight : headingHeight), 0)
    // The row the keyboard is on. Once it has been moved there, the row is
    // remembered, with the query it was found under.
    property int current: -1
    property var held
    property string asked: ""
    // The rows come under headings, which say what the details would.
    readonly property bool grouped: rows.length > 0 && rows[0].header !== undefined
    // Where the pointer was last seen, in the window.
    property point pointer: Qt.point(-1, -1)

    signal chosen(var row)
    // Shift with Delete, on a row: for a list that can let one go.
    signal dropped(var row)

    implicitWidth: 600
    implicitHeight: column.height

    // New rows for the same query are the list changing underneath: a choice
    // that was made stays with its row. Otherwise the first row is chosen.
    onRowsChanged: {
        const kept = field.text === asked && held !== undefined ? rows.findIndex(row => row.key === held) : -1;
        if (kept < 0)
            held = undefined;
        asked = field.text;
        current = kept >= 0 ? kept : step(-1, 1);
    }
    onCurrentChanged: reveal()
    Component.onCompleted: field.forceActiveFocus()

    // Brings the chosen row into view; the first comes with any heading over it.
    function reveal() {
        if (current === step(-1, 1))
            list.positionViewAtBeginning();
        else if (current >= 0)
            list.positionViewAtIndex(current, ListView.Contain);
    }

    // Moves the choice to a row, which it then stays with.
    function choose(index) {
        if (index < 0)
            return;
        current = index;
        held = rows[index].key;
    }

    // The next row that is not a heading, going round at the ends.
    function step(from, by) {
        for (let tried = 0, at = from; tried < rows.length; tried++) {
            at = (at + by + rows.length) % rows.length;
            if (rows[at].header === undefined)
                return at;
        }
        return -1;
    }

    // A screenful on, stopping at the ends.
    function page(by) {
        let at = Math.max(0, Math.min(rows.length - 1, current + by * shown));
        while (at >= 0 && at < rows.length && rows[at].header !== undefined)
            at -= by;
        if (at < rows.length)
            choose(at);
    }

    // The pointer picks a row only by moving. One that happens to lie under it
    // when the menu opens, or as the list changes beneath it, is left alone.
    function pointed(index, where) {
        if (pointer.x >= 0 && (where.x !== pointer.x || where.y !== pointer.y))
            choose(index);
        pointer = where;
    }

    // Down and up also answer to Tab and to Control with N and P or J and K.
    // Control with U empties the field, and with W takes off its last word.
    function key(event) {
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab || (ctrl && (event.key === Qt.Key_N || event.key === Qt.Key_J))) {
            choose(step(current, 1));
        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || (ctrl && (event.key === Qt.Key_P || event.key === Qt.Key_K))) {
            choose(step(current, -1));
        } else if (event.key === Qt.Key_PageDown) {
            page(1);
        } else if (event.key === Qt.Key_PageUp) {
            page(-1);
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (current >= 0)
                chosen(rows[current]);
        } else if (event.key === Qt.Key_Delete && (event.modifiers & Qt.ShiftModifier) !== 0) {
            if (current >= 0)
                dropped(rows[current]);
        } else if (event.key === Qt.Key_Escape) {
            Shell.menu = "";
        } else if (ctrl && event.key === Qt.Key_U) {
            field.clear();
        } else if (ctrl && event.key === Qt.Key_W) {
            field.text = field.text.replace(/\S*\s*$/, "");
        } else {
            return;
        }
        event.accepted = true;
    }

    // How far down the list the view is, in the margin beside it.
    Rectangle {
        visible: list.visible && list.contentHeight > list.height + 1
        x: root.width + 3
        y: list.y + list.visibleArea.yPosition * list.height
        width: 3
        height: Math.max(24, list.visibleArea.heightRatio * list.height)
        radius: 1.5
        color: Qt.alpha(Theme.foreground, 0.22)
    }

    Column {
        id: column

        width: parent.width
        spacing: 6

        Item {
            width: parent.width
            height: 46

            Icon {
                x: 8
                width: 34
                height: parent.height
                glyph: root.glyph
                size: 19
                color: Theme.muted
            }

            TextInput {
                id: field

                anchors.left: parent.left
                anchors.leftMargin: 54
                anchors.right: does.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                clip: true
                focus: true
                color: Theme.foreground
                selectionColor: Qt.alpha(Theme.accent, 0.45)
                selectedTextColor: Theme.foreground
                font.family: Theme.serif
                font.pixelSize: 18

                Keys.onPressed: event => root.key(event)
                // The caret holds still while it is being moved.
                onCursorPositionChanged: {
                    blink.lit = true;
                    blink.restart();
                }

                cursorDelegate: Rectangle {
                    width: 2
                    radius: 1
                    color: Theme.accent
                    opacity: blink.lit ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 80
                        }
                    }
                }

                Timer {
                    id: blink

                    property bool lit: true

                    interval: 530
                    running: true
                    repeat: true
                    onTriggered: lit = !lit
                }

                Text {
                    visible: field.text === ""
                    text: root.hint
                    color: Qt.alpha(Theme.muted, 0.8)
                    font.family: Theme.serif
                    font.pixelSize: 18
                    font.italic: true
                }
            }

            // What Return does.
            Row {
                id: does

                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                opacity: root.current >= 0 ? 1 : 0.35

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.effectsDuration
                    }
                }

                Caption {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.verb
                }

                Icon {
                    width: 18
                    height: 18
                    glyph: "\u{f0311}"
                    size: 15
                    color: Theme.muted
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.outline
        }

        ListView {
            id: list

            width: parent.width
            height: Math.min(root.fullHeight, root.shown * root.rowHeight)
            visible: root.rows.length > 0
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.rows
            onModelChanged: root.reveal()

            delegate: Item {
                id: row

                required property var modelData
                required property int index
                readonly property bool heading: modelData.header !== undefined
                readonly property bool selected: index === root.current
                readonly property string icon: modelData.icon ?? ""
                readonly property string glyph: modelData.glyph ?? ""
                readonly property string thumb: modelData.thumb ?? ""

                width: list.width
                height: heading ? root.headingHeight : root.rowHeight

                Caption {
                    visible: row.heading
                    x: 12
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 5
                    text: (row.modelData.header ?? "").toUpperCase()
                }

                Rectangle {
                    visible: !row.heading
                    anchors.fill: parent
                    anchors.topMargin: 1
                    anchors.bottomMargin: 1
                    radius: 10
                    color: row.selected ? Qt.alpha(Theme.accent, 0.16) : "transparent"
                }

                IconImage {
                    visible: row.icon !== ""
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 30
                    source: row.icon
                }

                // For want of an icon, an application's initial; or a symbol,
                // a glyph, or a picture made small.
                ClippingRectangle {
                    id: tile

                    visible: !row.heading && row.icon === ""
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: Math.min(34, row.height - 6)
                    radius: 9
                    color: row.selected ? Qt.alpha(Theme.accent, 0.16) : Theme.raised

                    Text {
                        visible: row.glyph === "" && row.thumb === ""
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: row.modelData.symbol ?? (row.modelData.title ?? "").charAt(0).toUpperCase()
                        color: Theme.foreground
                        font.family: Theme.serif
                        font.pixelSize: 19
                    }

                    // Centred by its ink, as an Icon is, but still: a row
                    // coming into view is not a glyph changing.
                    Text {
                        id: mark

                        visible: row.glyph !== ""
                        x: Math.round((tile.width - ink.tightBoundingRect.width) / 2 - ink.tightBoundingRect.x)
                        y: Math.round((tile.height - ink.tightBoundingRect.height) / 2 - baselineOffset - ink.tightBoundingRect.y)
                        text: row.glyph
                        color: Theme.muted
                        font.family: Theme.glyphs
                        font.pixelSize: 16

                        TextMetrics {
                            id: ink

                            font: mark.font
                            text: row.glyph
                        }
                    }

                    Image {
                        visible: row.thumb !== ""
                        anchors.fill: parent
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(68, 68)
                        source: row.thumb
                    }
                }

                Text {
                    id: title

                    visible: !row.heading
                    x: 54
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, (row.width - x - 14) * (detail.visible ? root.titleShare : 1))
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: row.modelData.title ?? ""
                    color: Theme.foreground
                    font.family: Theme.serif
                    font.pixelSize: 15
                }

                Text {
                    id: detail

                    visible: !row.heading && !root.grouped && text !== ""
                    anchors.left: title.right
                    anchors.leftMargin: 16
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.baseline: title.baseline
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: root.labels ? (row.modelData.detail ?? "").toUpperCase() : row.modelData.detail ?? ""
                    color: Theme.muted
                    font.family: root.labels ? Theme.mono : Theme.serif
                    font.pixelSize: root.labels ? 10 : 13
                    font.letterSpacing: root.labels ? 1.2 : 0
                }

                HoverHandler {
                    enabled: !row.heading
                    onPointChanged: root.pointed(row.index, point.scenePosition)
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: !row.heading
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.chosen(row.modelData)
                }
            }

        }

        Text {
            visible: root.rows.length === 0 && field.text !== ""
            width: parent.width
            height: 52
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: root.none
            color: Theme.muted
            font.family: Theme.serif
            font.pixelSize: 14
            font.italic: true
        }
    }
}
