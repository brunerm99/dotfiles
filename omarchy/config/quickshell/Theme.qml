pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Workbench look for the shell: palette, type, sizes and motion.
Singleton {
    id: root

    // Read from the palette's file; these stand in until it has loaded.
    property color background: "#e8e0d8"
    property color foreground: "#243239"
    property color muted: "#46585e"
    property color accent: "#914312"
    property color active: "#914312"
    property color warning: "#774917"
    property color critical: "#9f332e"
    property color good: "#176032"

    readonly property bool dark: background.hslLightness < 0.5
    property bool animate: false
    property bool blur: false
    property bool shadows: false
    // Without compositor blur, text behind a translucent panel shows through.
    readonly property real surfaceOpacity: blur ? (dark ? 0.9 : 0.93) : 1
    readonly property color raised: Qt.alpha(foreground, 0.07)
    readonly property color outline: Qt.alpha(foreground, 0.14)
    readonly property color shadow: Qt.rgba(0, 0, 0, dark ? 0.45 : 0.25)

    readonly property string mono: "IBM Plex Mono"
    readonly property string serif: "IBM Plex Serif"
    readonly property string glyphs: "JetBrainsMono Nerd Font"

    readonly property int barWidth: 46
    readonly property int border: 8
    readonly property int rounding: 18
    readonly property int slot: 30
    readonly property int iconSize: 17

    // Material 3 motion: spatial curves overshoot a little, effect curves do not.
    readonly property var standard: [0.2, 0, 0, 1, 1, 1]
    readonly property var emphasized: [0.05, 0, 2 / 15, 0.06, 1 / 6, 0.4, 5 / 24, 0.82, 0.25, 1, 1, 1]
    readonly property var decelerate: [0.05, 0.7, 0.1, 1, 1, 1]
    readonly property var accelerate: [0.3, 0, 0.8, 0.15, 1, 1]
    readonly property var spatial: [0.38, 1.21, 0.22, 1, 1, 1]
    readonly property var spatialFast: [0.42, 1.67, 0.21, 0.9, 1, 1]
    readonly property var effects: [0.34, 0.8, 0.34, 1, 1, 1]
    readonly property int spatialDuration: duration(500)
    readonly property int spatialFastDuration: duration(350)
    readonly property int effectsDuration: duration(200)

    function duration(ms) {
        return animate ? ms : 0;
    }

    Process {
        id: effectsProbe
        running: true
        command: ["hyprctl", "-j", "--batch", "getoption animations:enabled ; getoption decoration:blur:enabled ; getoption decoration:shadow:enabled"]
        stdout: SplitParser {
            onRead: line => {
                if (!line.startsWith("{"))
                    return;
                const setting = JSON.parse(line);
                if (setting.option === "animations:enabled")
                    root.animate = setting.bool;
                if (setting.option === "decoration:blur:enabled")
                    root.blur = setting.bool;
                if (setting.option === "decoration:shadow:enabled")
                    root.shadows = setting.bool;
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded")
                effectsProbe.running = true;
        }
    }

    function reload() {
        palette.reload();
    }

    // Use the current Omarchy palette. In Workbench Light the darker cursor
    // colour provides the same readable orange as Kraken's light sidebar.
    function apply(toml) {
        const colors = {};
        const pattern = /^([a-z0-9_]+)\s*=\s*["'](#[0-9a-fA-F]{6})["']/gm;
        let match;
        while ((match = pattern.exec(toml)) !== null)
            colors[match[1]] = match[2];
        if (!colors.background || !colors.foreground)
            return;
        background = colors.background;
        foreground = colors.foreground;
        muted = colors.color8 || colors.foreground;
        const light = Qt.alpha(colors.background, 1).hslLightness >= 0.5;
        accent = (light && colors.cursor) || colors.accent || colors.color4 || colors.foreground;
        active = colors.cursor || colors.accent || colors.foreground;
        warning = colors.color3 || colors.foreground;
        critical = colors.color1 || colors.foreground;
        good = colors.color2 || colors.foreground;
    }

    Behavior on background { ColorAnimation { duration: root.duration(450) } }
    Behavior on foreground { ColorAnimation { duration: root.duration(450) } }
    Behavior on muted { ColorAnimation { duration: root.duration(450) } }
    Behavior on accent { ColorAnimation { duration: root.duration(450) } }
    Behavior on active { ColorAnimation { duration: root.duration(450) } }
    Behavior on warning { ColorAnimation { duration: root.duration(450) } }
    Behavior on critical { ColorAnimation { duration: root.duration(450) } }
    Behavior on good { ColorAnimation { duration: root.duration(450) } }

    readonly property string current: Quickshell.env("HOME") + "/.local/state/omarchy/current/"

    FileView {
        id: palette
        path: root.current + "theme/colors.toml"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.apply(text())
    }

    // Omarchy replaces the entire theme directory when switching themes.
    FileView {
        path: root.current + "theme.generation"
        watchChanges: true
        onFileChanged: root.reload()
    }

    IpcHandler {
        target: "theme"

        function reload(): void {
            root.reload();
        }
    }
}
