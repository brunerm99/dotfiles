pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.components

// Quick system figures: load on the processor and graphics card, memory,
// temperatures, and how full each disk is. Click the bar icon for the full monitor.
Column {
    id: root

    required property var ctx

    // The latest line from the figures script, or null before the first.
    property var stats: null

    function size(bytes) {
        const gigabytes = bytes / 1024 ** 3;
        return gigabytes >= 1000 ? (gigabytes / 1024).toFixed(2) + " TB" : gigabytes >= 100 ? Math.round(gigabytes) + " GB" : gigabytes.toFixed(1) + " GB";
    }

    function degrees(value) {
        return value === null || value === undefined ? "" : " · " + Math.round(value) + "°C";
    }

    function uptime(seconds) {
        const hours = Math.floor(seconds / 3600);
        const minutes = Math.floor(seconds % 3600 / 60);
        return hours >= 24 ? Math.floor(hours / 24) + "d " + hours % 24 + "h" : hours > 0 ? hours + "h " + minutes + "m" : minutes + "m";
    }

    // Amber when getting full, red when nearly so.
    function tone(percent) {
        return percent >= 92 ? Theme.critical : percent >= 80 ? Theme.warning : Theme.active;
    }

    width: 300
    spacing: 12

    // Runs only while the popout is open.
    Process {
        command: [Quickshell.shellDir + "/scripts/system-stats.py"]
        running: true

        stdout: SplitParser {
            onRead: line => {
                try {
                    root.stats = JSON.parse(line);
                } catch (error) {}
            }
        }
    }

    Column {
        width: parent.width
        spacing: 8

        Item {
            width: parent.width
            height: 14

            Caption {
                anchors.verticalCenter: parent.verticalCenter
                text: "SYSTEM"
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.stats ? "up " + root.uptime(root.stats.uptime) : ""
                color: Theme.muted
                font.family: Theme.serif
                font.pixelSize: 12
            }
        }

        Meter {
            width: parent.width
            label: "Processor"
            percent: root.stats?.cpu ?? 0
            readout: root.stats ? Math.round(root.stats.cpu) + "%" + root.degrees(root.stats.cpuTemp) : ""
        }

        Meter {
            width: parent.width
            label: "Memory"
            percent: root.stats ? 100 * root.stats.memUsed / root.stats.memTotal : 0
            tint: root.tone(percent)
            readout: root.stats ? root.size(root.stats.memUsed) + " of " + root.size(root.stats.memTotal) : ""
        }

        Meter {
            width: parent.width
            readonly property var gpu: root.stats?.gpu
            visible: !!gpu
            label: gpu?.maxMhz ? "GPU clock" : "Graphics"
            percent: gpu?.maxMhz ? 100 * gpu.mhz / gpu.maxMhz : gpu?.busy ?? 0
            readout: !gpu ? "" : gpu.maxMhz ? gpu.mhz + " of " + gpu.maxMhz + " MHz" : gpu.busy + "%" + root.degrees(gpu.temp) + " · " + root.size(gpu.vramUsed)
        }
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.outline
    }

    Column {
        width: parent.width
        spacing: 8

        Caption {
            text: "STORAGE"
        }

        Repeater {
            model: root.stats?.disks ?? []

            Meter {
                required property var modelData

                width: root.width
                label: modelData.mount
                percent: modelData.percent
                tint: root.tone(percent)
                readout: root.size(modelData.used) + " of " + root.size(modelData.size)
            }
        }
    }

    // A name, a figure, and a bar showing how much of the whole it is.
    component Meter: Item {
        id: meter

        property string label
        property string readout
        property real percent: 0
        property color tint: Theme.active

        implicitHeight: 32

        Text {
            anchors.left: parent.left
            anchors.right: figure.left
            anchors.rightMargin: 8
            elide: Text.ElideMiddle
            textFormat: Text.PlainText
            text: meter.label
            color: Theme.foreground
            font.family: Theme.serif
            font.pixelSize: 14
        }

        Text {
            id: figure

            anchors.right: parent.right
            anchors.baseline: parent.top
            anchors.baselineOffset: 15
            text: meter.readout
            color: Theme.muted
            font.family: Theme.mono
            font.pixelSize: 12
        }

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 6
            radius: 3
            color: Theme.raised

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, meter.percent / 100))
                height: parent.height
                radius: 3
                color: meter.tint

                Behavior on width {
                    Anim {
                        duration: Theme.spatialFastDuration
                        easing.bezierCurve: Theme.emphasized
                    }
                }

                Behavior on color {
                    CAnim {}
                }
            }
        }
    }
}
