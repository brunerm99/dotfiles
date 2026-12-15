pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import qs
import qs.services

// The sound being played as a spectrum: level against frequency, from 20 Hz at
// the left to 20 kHz at the right, with a line at each power of ten.
Item {
    id: root

    // The ends of the scale, as in the script.
    readonly property real lowest: 20
    readonly property real highest: 20000
    // The level in each band, from 0 to 1, lowest band first.
    property var levels: []
    // The trace, and the same closed along the foot for the tint under it.
    readonly property var trace: {
        const count = levels.length;
        if (count < 2)
            return [Qt.point(0, foot), Qt.point(width, foot)];
        return levels.map((level, index) => Qt.point(index / (count - 1) * width, foot - level * (foot - 1)));
    }
    readonly property var under: trace.concat([Qt.point(width, foot), Qt.point(0, foot)])
    readonly property real foot: height - 1

    // How far along the scale a frequency is, from 0 to 1.
    function along(frequency) {
        return Math.log(frequency / lowest) / Math.log(highest / lowest);
    }

    implicitHeight: 52

    // Listens only while the popout is open.
    Process {
        command: [Shell.python, Quickshell.shellDir + "/scripts/spectrum.py"]
        running: true

        stdout: SplitParser {
            onRead: line => root.levels = line.split(" ").map(value => Number(value) / 255)
        }
    }

    Repeater {
        model: [
            {
                at: 100,
                name: "100"
            },
            {
                at: 1000,
                name: "1k"
            },
            {
                at: 10000,
                name: "10k"
            }
        ]

        Item {
            id: mark

            required property var modelData

            x: Math.round(root.along(modelData.at) * root.width)
            height: root.height

            Rectangle {
                width: 1
                height: parent.height
                color: Theme.outline
            }

            Text {
                x: 4
                text: mark.modelData.name
                color: Theme.muted
                opacity: 0.75
                font.family: Theme.mono
                font.pixelSize: 9
            }
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: "transparent"
            fillColor: Qt.alpha(Theme.accent, 0.16)

            PathPolyline {
                path: root.under
            }
        }

        ShapePath {
            strokeColor: Theme.accent
            strokeWidth: 1.5
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.RoundCap

            PathPolyline {
                path: root.trace
            }
        }
    }
}
