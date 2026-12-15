pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs
import qs.components

// One direction of sound, out or in: its level, and the devices to choose from.
Column {
    id: root

    required property bool output

    // The device in use, and every device it could be: hardware or virtual, but
    // not the streams that programs open.
    readonly property PwNode node: output ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource
    readonly property int kind: output ? PwNodeType.AudioSink : PwNodeType.AudioSource
    readonly property var choices: Pipewire.nodes.values.filter(each => (each.type & root.kind) === root.kind && !(each.type & PwNodeType.Stream)).sort((a, b) => a.description.localeCompare(b.description))
    readonly property real level: node?.audio?.volume ?? 0
    readonly property bool muted: node?.audio?.muted ?? false

    // PipeWire runs the card, the profile and (for HDMI) the screen into one long
    // name. Lead with the part that tells devices apart.
    function describe(device) {
        const full = device.description || device.nickname || device.name;
        const profile = device.properties?.["device.profile.description"] ?? "";
        const screen = full.match(/^(.+) \[(.+)\]$/);
        if (screen)
            return {
                title: screen[2],
                detail: screen[1]
            };
        if (profile !== "" && full.endsWith(" " + profile))
            return {
                title: full.slice(0, -profile.length - 1),
                detail: profile
            };
        return {
            title: full,
            detail: profile
        };
    }

    function glyphFor(device) {
        const form = device.properties?.["device.form-factor"] ?? "";
        const text = (device.name + " " + device.description).toLowerCase();
        if (/^(headset|headphone|hands-free)$/.test(form) || /head(set|phone)/.test(text))
            return "\u{f02cb}";
        if (form === "webcam" || text.includes("webcam"))
            return "\u{f05a0}";
        if (form === "tv" || /hdmi|displayport/.test(text))
            return "\u{f0379}";
        if (text.includes("bluez"))
            return "\u{f00af}";
        if (device.properties?.["device.bus"] === "usb")
            return "\u{f0553}";
        return output ? "\u{f04c3}" : "\u{f036c}";
    }

    spacing: 4

    // Levels and device properties are only live for nodes that are tracked.
    PwObjectTracker {
        objects: [root.node, ...root.choices]
    }

    Caption {
        text: root.output ? "OUTPUT" : "INPUT"
    }

    LevelRow {
        width: parent.width
        visible: !!root.node
        value: root.level
        readout: Math.round(root.level * 100) + "%"
        dim: root.muted
        toggles: true
        glyph: root.output ? (root.muted ? "\u{f075f}" : "\u{f057e}") : (root.muted ? "\u{f036d}" : "\u{f036c}")
        onMoved: value => {
            if (root.node?.audio)
                root.node.audio.volume = value;
        }
        onToggled: {
            if (root.node?.audio)
                root.node.audio.muted = !root.muted;
        }
    }

    Text {
        visible: root.choices.length === 0
        text: root.output ? "No output devices." : "No input devices."
        color: Theme.muted
        font.family: Theme.serif
        font.pixelSize: 13
    }

    Repeater {
        model: ScriptModel {
            values: root.choices
        }

        ChoiceRow {
            id: choice

            required property PwNode modelData
            readonly property var info: root.describe(modelData)

            width: root.width
            glyph: root.glyphFor(modelData)
            title: info.title
            detail: info.detail
            chosen: modelData === root.node
            // The session manager makes it the default once it accepts the choice.
            onClicked: {
                if (root.output)
                    Pipewire.preferredDefaultAudioSink = choice.modelData;
                else
                    Pipewire.preferredDefaultAudioSource = choice.modelData;
            }
        }
    }
}
