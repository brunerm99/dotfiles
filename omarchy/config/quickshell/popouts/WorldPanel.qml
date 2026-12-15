pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.components
import qs.services

// The time in other cities. Drag any city's daylight strip to move every clock
// to another moment; they return to now when released.
Column {
    id: root

    required property var ctx

    // Minutes added to every clock while a strip is dragged.
    property real scrub: 0
    property bool scrubbing: false
    readonly property date here: Time.shifted(Time.localOffset + scrub)

    function pick(result) {
        if (!result.saved)
            Zones.add(result.zone, result.label);
        input.text = "";
    }

    function span(minutes) {
        const total = Math.abs(Math.round(minutes));
        const hours = Math.floor(total / 60);
        const rest = total % 60;
        return (minutes < 0 ? "−" : "+") + (hours ? hours + "h" : "") + (rest || !hours ? (hours ? " " : "") + rest + "m" : "");
    }

    width: 330
    spacing: 12

    // A pinned panel has the keyboard: typing goes straight to the city search.
    Connections {
        target: root.ctx

        function onPinnedChanged() {
            if (root.ctx.pinned)
                input.forceActiveFocus();
        }
    }

    Component.onCompleted: {
        if (ctx.pinned)
            input.forceActiveFocus();
    }

    onScrubbingChanged: {
        if (scrubbing)
            settle.stop();
        else
            settle.restart();
    }

    SequentialAnimation {
        id: settle

        PauseAnimation {
            duration: 700
        }

        Anim {
            target: root
            property: "scrub"
            to: 0
            duration: Theme.duration(600)
            easing.bezierCurve: Theme.emphasized
        }
    }

    // ---- how far the clocks have been moved
    Item {
        width: parent.width
        height: 16

        Caption {
            anchors.verticalCenter: parent.verticalCenter
            text: "WORLD CLOCK"
        }

        Text {
            textFormat: Text.PlainText
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.scrub !== 0
            text: root.span(root.scrub) + " from now"
            color: Theme.accent
            font.family: Theme.mono
            font.pixelSize: 11
        }
    }

    // ---- world clock
    Column {
        width: parent.width
        spacing: 2

        Repeater {
            model: Zones.zones

            ZoneRow {
                required property var modelData

                zone: modelData
                panel: root
                width: root.width
            }
        }

        Text {
            textFormat: Text.PlainText
            visible: Zones.zones.length === 0
            leftPadding: 6
            text: "No cities yet."
            color: Theme.muted
            font.family: Theme.serif
            font.pixelSize: 13
        }
    }

    // ---- add a city
    Column {
        width: parent.width
        spacing: 4

        Rectangle {
            width: parent.width
            height: 36
            radius: 10
            color: Theme.raised
            border.width: 1
            border.color: input.activeFocus ? Qt.alpha(Theme.accent, 0.7) : Theme.outline

            Behavior on border.color {
                CAnim {}
            }

            Icon {
                id: glass

                anchors.verticalCenter: parent.verticalCenter
                x: 3
                glyph: "\u{f0349}"
                size: 15
                color: Theme.muted
            }

            TextInput {
                id: input

                anchors.left: glass.right
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                clip: true
                color: Theme.foreground
                selectionColor: Qt.alpha(Theme.accent, 0.45)
                selectedTextColor: Theme.foreground
                font.family: Theme.serif
                font.pixelSize: 14

                onTextChanged: Zones.search(text)
                Keys.onReturnPressed: {
                    if (Zones.results.length > 0)
                        root.pick(Zones.results[0]);
                }
                Keys.onEscapePressed: {
                    if (text !== "")
                        text = "";
                    else
                        root.ctx.close();
                }

                Text {
                    textFormat: Text.PlainText
                    visible: input.text === ""
                    text: "Add a city"
                    color: Theme.muted
                    font: input.font
                }
            }

            // Typing needs the keyboard, which only a pinned popout holds.
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.IBeamCursor
                onPressed: event => {
                    root.ctx.pin();
                    input.forceActiveFocus();
                    event.accepted = false;
                }
            }
        }

        Repeater {
            model: input.text.trim() === "" ? [] : Zones.results

            Item {
                id: result

                required property var modelData

                width: root.width
                height: 40

                StateLayer {
                    anchors.fill: parent
                    radius: 10
                    centred: false
                    acceptedButtons: Qt.LeftButton
                    onClicked: root.pick(result.modelData)
                }

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.right: time.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        textFormat: Text.PlainText
                        width: parent.width
                        elide: Text.ElideRight
                        text: result.modelData.label
                        color: result.modelData.saved ? Theme.muted : Theme.foreground
                        font.family: Theme.serif
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }

                    Text {
                        textFormat: Text.PlainText
                        width: parent.width
                        elide: Text.ElideRight
                        text: (result.modelData.region || result.modelData.zone) + (result.modelData.saved ? " · added" : "")
                        color: Theme.muted
                        font.family: Theme.mono
                        font.pixelSize: 11
                    }
                }

                Text {
                    textFormat: Text.PlainText
                    id: time

                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: Time.hhmm(Time.shifted(result.modelData.offset))
                    color: Theme.muted
                    font.family: Theme.mono
                    font.pixelSize: 14
                }
            }
        }

        Text {
            textFormat: Text.PlainText
            visible: input.text.trim() !== "" && Zones.results.length === 0
            leftPadding: 10
            topPadding: 4
            text: "No matching city."
            color: Theme.muted
            font.family: Theme.serif
            font.pixelSize: 13
        }
    }
}
