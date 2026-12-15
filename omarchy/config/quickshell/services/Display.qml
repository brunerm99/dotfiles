pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Use the same hardware controls as Odell's brightness keys. The built-in
// panel has a backlight; Omarchy uses DDC for supported external screens.
Singleton {
    id: root

    readonly property int dimmest: 1
    readonly property int coolest: 6500
    readonly property int warmest: 2000
    property int temperature: coolest

    signal brightnessUpdated(string monitor)

    function stepBrightness(monitor, steps) {
        writeBrightness(monitor, steps > 0 ? "+5%" : "5%-");
    }

    function setBrightness(monitor, percent) {
        writeBrightness(monitor, Math.round(Math.max(dimmest, Math.min(100, percent))) + "%");
    }

    // While a slider is being dragged, keep only the latest pending value.
    function writeBrightness(monitor, value) {
        if (backlight.running) {
            backlight.next = [monitor, value];
            return;
        }
        backlight.monitor = monitor;
        backlight.exec(["omarchy", "brightness", "display", "--no-osd", "--monitor", monitor, value]);
    }

    Process {
        id: backlight

        property string monitor
        property var next: null

        onExited: Qt.callLater(() => {
            const pending = next;
            next = null;
            if (pending)
                root.writeBrightness(...pending);
            else
                root.brightnessUpdated(monitor);
        })
    }

    // hyprsunset starts on demand. With it stopped the screen is untinted.
    function refresh() {
        if (!warmth.running && !probe.running)
            probe.running = true;
    }

    function setTemperature(kelvin) {
        temperature = Math.round(Math.max(warmest, Math.min(coolest, kelvin)) / 100) * 100;
        if (warmth.running) {
            warmth.pending = temperature;
            return;
        }
        warmth.exec(["sh", "-c",
            "hyprctl hyprsunset temperature >/dev/null 2>&1 || omarchy toggle nightlight >/dev/null; " +
            "hyprctl hyprsunset temperature \"$1\" >/dev/null || exit 1; " +
            "if [ \"$1\" = 6500 ]; then hyprctl hyprsunset identity >/dev/null; fi; " +
            "omarchy shell -q nightlight refresh", "warmth", String(temperature)]);
    }

    function toggleNight() {
        if (!warmth.running)
            warmth.exec(["omarchy", "toggle", "nightlight"]);
    }

    Process {
        id: probe

        command: ["sh", "-c", "hyprctl hyprsunset temperature 2>/dev/null"]

        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                if (!warmth.running)
                    root.temperature = Number(text.trim()) || root.coolest;
            }
        }
    }

    Process {
        id: warmth

        property int pending: 0

        onExited: Qt.callLater(() => {
            const next = pending;
            pending = 0;
            if (next)
                root.setTemperature(next);
            else
                root.refresh();
        })
    }
}
