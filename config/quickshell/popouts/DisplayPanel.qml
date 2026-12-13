import QtQuick
import qs
import qs.services

// The screen: how bright, how warm, and light or dark.
Column {
    id: root

    required property var ctx

    readonly property int brightnessSpan: 100 - Display.dimmest
    readonly property int warmthSpan: Display.coolest - Display.warmest

    width: 270
    spacing: 12

    Component.onCompleted: Display.refresh()

    Column {
        width: parent.width
        spacing: 4

        Caption {
            text: "BRIGHTNESS"
        }

        LevelRow {
            width: parent.width
            glyph: "\u{f00df}"
            value: (Display.brightness - Display.dimmest) / root.brightnessSpan
            readout: Display.brightness + "%"
            dim: !Display.available
            step: 10 / root.brightnessSpan
            onMoved: value => Display.setBrightness(Display.dimmest + value * root.brightnessSpan)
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
            dim: !Display.available
            step: 500 / root.warmthSpan
            onMoved: value => Display.setTemperature(Display.coolest - value * root.warmthSpan)
        }
    }

    Text {
        visible: !Display.available
        text: "hyprsunset is not running."
        color: Theme.muted
        font.family: Theme.serif
        font.pixelSize: 13
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.outline
    }

    ActionRow {
        width: parent.width
        glyph: "\u{f0594}"
        text: "Dark mode"
        onClicked: Appearance.toggle()

        Toggle {
            on: Theme.dark
        }
    }
}
