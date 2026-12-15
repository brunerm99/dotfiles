import QtQuick
import Quickshell.Io
import qs
import qs.services

// The screen: how bright, how warm, and light or dark.
Column {
    id: root

    required property var ctx

    readonly property string monitor: ctx.window.screen.name
    property int brightness: -1
    readonly property int brightnessSpan: 100 - Display.dimmest
    readonly property int warmthSpan: Display.coolest - Display.warmest

    width: 270
    spacing: 12

    // Re-read while the panel is open so the laptop's brightness keys and
    // night-light shortcut also move the sliders.
    Timer {
        interval: 2000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            Display.refresh();
            probe.running = true;
        }
    }

    Connections {
        target: Display

        function onBrightnessUpdated(monitor) {
            if (root.monitor === monitor)
                probe.running = true;
        }
    }

    Process {
        id: probe

        command: ["omarchy", "brightness", "display", "--monitor", root.monitor]
        stdout: StdioCollector {
            onStreamFinished: {
                const value = text.trim();
                root.brightness = /^\d+$/.test(value) ? Number(value) : -1;
            }
        }
    }

    Column {
        width: parent.width
        spacing: 4

        Caption {
            text: "BRIGHTNESS"
        }

        LevelRow {
            width: parent.width
            glyph: "\u{f00df}"
            enabled: root.brightness >= 0
            value: (root.brightness - Display.dimmest) / root.brightnessSpan
            readout: enabled ? root.brightness + "%" : "N/A"
            dim: !enabled
            step: 5 / root.brightnessSpan
            onMoved: value => {
                root.brightness = Math.round(Display.dimmest + value * root.brightnessSpan);
                Display.setBrightness(root.monitor, root.brightness);
            }
        }
    }

    Column {
        width: parent.width
        spacing: 4

        Caption {
            text: "WARMTH"
        }

        // Warmer to the right, so the kelvin figure falls as the knob moves up.
        LevelRow {
            width: parent.width
            glyph: "\u{f050f}"
            tint: Theme.warning
            value: (Display.coolest - Display.temperature) / root.warmthSpan
            readout: Display.temperature + "K"
            step: 500 / root.warmthSpan
            onMoved: value => Display.setTemperature(Display.coolest - value * root.warmthSpan)
        }
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.outline
    }

    ActionRow {
        width: parent.width
        glyph: "\u{f0594}"
        text: "System dark mode"
        onClicked: Appearance.toggle()

        Toggle {
            on: Appearance.dark
        }
    }
}
