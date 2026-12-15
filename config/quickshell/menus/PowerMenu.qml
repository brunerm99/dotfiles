pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.components
import qs.services

// The power menu. Arrows or Tab move along it and Return does what is chosen.
// Typing the start of a name goes to it, as in the list this replaces.
Item {
    id: root

    // Sits in the middle of the screen, where a list hangs from a fixed top.
    readonly property bool centred: true
    property int current: 0
    // What has been typed towards a name, forgotten after a pause.
    property string typed: ""
    // Where the pointer was last seen, in the window.
    property point pointer: Qt.point(-1, -1)

    implicitWidth: tiles.width
    implicitHeight: tiles.height
    focus: true

    Component.onCompleted: forceActiveFocus()

    function fits(action) {
        return action.name.toLowerCase().startsWith(typed);
    }

    // A letter carries on what was typed if a name goes on that way, and
    // otherwise starts again from itself.
    function type(letter) {
        for (const tried of [typed + letter, letter]) {
            const at = Power.actions.findIndex(action => action.name.toLowerCase().startsWith(tried));
            if (at < 0)
                continue;
            typed = tried;
            current = at;
            forget.restart();
            return;
        }
    }

    function run(action) {
        Shell.menu = "";
        Power.run(action);
    }

    // The pointer chooses only by moving: a tile that happens to lie under it
    // when the menu opens is left alone.
    function pointed(index, where) {
        if (pointer.x >= 0 && (where.x !== pointer.x || where.y !== pointer.y))
            current = index;
        pointer = where;
    }

    Keys.onPressed: event => {
        const count = Power.actions.length;
        const plain = (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) === 0;
        if (event.key === Qt.Key_Right || event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
            current = (current + 1) % count;
            typed = "";
        } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) {
            current = (current + count - 1) % count;
            typed = "";
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            run(Power.actions[current]);
        } else if (event.key === Qt.Key_Escape) {
            Shell.menu = "";
        } else if (event.key === Qt.Key_Backspace) {
            typed = typed.slice(0, -1);
        } else if (plain && /^[a-z]$/i.test(event.text)) {
            type(event.text.toLowerCase());
        } else {
            return;
        }
        event.accepted = true;
    }

    Timer {
        id: forget

        interval: 1500
        onTriggered: root.typed = ""
    }

    Row {
        id: tiles

        spacing: 10

        Repeater {
            model: Power.actions

            Item {
                id: tile

                required property var modelData
                required property int index
                readonly property bool chosen: index === root.current
                readonly property color ink: chosen ? Theme.background : Theme.foreground

                width: 124
                height: 112
                opacity: root.fits(modelData) ? 1 : 0.4

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.effectsDuration
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: 14
                    color: tile.chosen ? Theme.active : Theme.raised

                    Behavior on color {
                        CAnim {}
                    }
                }

                StateLayer {
                    anchors.fill: parent
                    radius: 14
                    centred: false
                    tint: tile.ink
                    // No tint for a tile the pointer only happens to rest on.
                    hoverEnabled: tile.chosen
                    acceptedButtons: Qt.LeftButton
                    onClicked: root.run(tile.modelData)
                }

                HoverHandler {
                    onPointChanged: root.pointed(tile.index, point.scenePosition)
                }

                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 22
                    width: 40
                    height: 40
                    glyph: tile.modelData.glyph
                    size: 30
                    color: tile.ink
                }

                // The letters typed towards this name are underlined in it.
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 16
                    textFormat: Text.StyledText
                    text: root.typed !== "" && root.fits(tile.modelData) ? "<u>" + tile.modelData.name.slice(0, root.typed.length) + "</u>" + tile.modelData.name.slice(root.typed.length) : tile.modelData.name
                    color: tile.ink
                    font.family: Theme.serif
                    font.pixelSize: 14

                    Behavior on color {
                        CAnim {}
                    }
                }
            }
        }
    }
}
