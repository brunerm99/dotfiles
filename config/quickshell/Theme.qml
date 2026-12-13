pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Workbench look for the shell: palette, type, sizes and motion.
Singleton {
    id: root

    // Which Workbench palette the shell wears: "light" or "dark" to keep that
    // one whatever the system does, or "system" to follow its light/dark mode.
    readonly property string wear: "light"

    // Read from the palette's file; these stand in until it has loaded.
    property color background: "#e8e0d8"
    property color foreground: "#243239"
    property color muted: "#46585e"
    property color accent: "#914312"
    property color active: "#914312"
    property color warning: "#774917"
    property color critical: "#9f332e"
    property color good: "#176032"

    // The system's mode, which is what the dark mode switch shows. The palette
    // the shell wears may be the other one.
    property bool dark: false
    readonly property bool darkPalette: background.hslLightness < 0.5
    // The frame, bar and popouts share one translucent surface; Hyprland blurs behind it.
    readonly property color surface: Qt.alpha(background, darkPalette ? 0.9 : 0.93)
    readonly property color raised: Qt.alpha(foreground, 0.07)
    readonly property color outline: Qt.alpha(foreground, 0.14)
    readonly property color shadow: Qt.rgba(0, 0, 0, darkPalette ? 0.45 : 0.25)

    readonly property string mono: "IBM Plex Mono"
    readonly property string serif: "IBM Plex Serif"
    readonly property string glyphs: "JetBrainsMonoNL Nerd Font"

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
    readonly property int spatialDuration: 500
    readonly property int spatialFastDuration: 350
    readonly property int effectsDuration: 200

    readonly property var names: ["background", "foreground", "muted", "accent", "active", "warning", "critical", "good"]

    function reload() {
        palette.reload();
    }

    function apply(css) {
        const pattern = /@define-color\s+([\w-]+)\s+(#[0-9a-fA-F]{6})\s*;/g;
        let match;
        while ((match = pattern.exec(css)) !== null)
            if (names.includes(match[1]))
                root[match[1]] = match[2];
    }

    Behavior on background { ColorAnimation { duration: 450 } }
    Behavior on foreground { ColorAnimation { duration: 450 } }
    Behavior on muted { ColorAnimation { duration: 450 } }
    Behavior on accent { ColorAnimation { duration: 450 } }
    Behavior on active { ColorAnimation { duration: 450 } }
    Behavior on warning { ColorAnimation { duration: 450 } }
    Behavior on critical { ColorAnimation { duration: 450 } }
    Behavior on good { ColorAnimation { duration: 450 } }

    // Each palette is a file of the shared Workbench theme. Following the
    // system means reading the pointer that the appearance script re-targets
    // between them.
    FileView {
        id: palette

        path: Quickshell.env("WORKBENCH_PALETTE") || Quickshell.env("HOME") + "/.config/waybar/" + (root.wear === "system" ? "colors.css" : "themes/" + root.wear + ".css")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.apply(text())
    }

    // The system's mode, now and at every change. A change is also the cue to
    // read the palette again: re-targeting the pointer is not a change to the
    // file it pointed at.
    Process {
        command: ["sh", "-c", "/usr/bin/gsettings get org.gnome.desktop.interface color-scheme; exec /usr/bin/gsettings monitor org.gnome.desktop.interface color-scheme"]
        running: true

        stdout: SplitParser {
            onRead: line => {
                root.dark = line.includes("prefer-dark");
                root.reload();
            }
        }
    }

    IpcHandler {
        target: "theme"

        function reload(): void {
            root.reload();
        }
    }
}
