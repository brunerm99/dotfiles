pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Screen brightness and warmth. hyprsunset applies both, as a gamma and a colour
// temperature: these monitors have no backlight to drive.
Singleton {
    id: root

    // Percent of full brightness, and colour temperature in kelvin.
    property int brightness: 100
    property int temperature: 6000
    // False while hyprsunset is not answering.
    property bool available: false

    // Any dimmer and the screen is too dark to find the slider again.
    readonly property int dimmest: 10
    readonly property int coolest: 6500
    readonly property int warmest: 2000
    // The two temperatures a click on the bar icon flips between.
    readonly property int day: 6000
    readonly property int night: 2500

    function setBrightness(percent) {
        brightness = Math.round(Math.max(dimmest, Math.min(100, percent)));
        flush();
    }

    function setTemperature(kelvin) {
        temperature = Math.round(Math.max(warmest, Math.min(coolest, kelvin)) / 100) * 100;
        flush();
    }

    function toggleNight() {
        setTemperature(temperature > 4000 ? night : day);
    }

    // Picks up changes made elsewhere, such as from a terminal.
    function refresh() {
        if (!writer.running)
            reader.running = true;
    }

    // One hyprctl at a time: while it runs, a drag's newer values wait, and only
    // the latest of them is sent.
    function flush() {
        if (writer.running)
            return;
        if (writer.brightness !== brightness) {
            writer.brightness = brightness;
            writer.exec(["hyprctl", "hyprsunset", "gamma", String(brightness)]);
        } else if (writer.temperature !== temperature) {
            writer.temperature = temperature;
            writer.exec(["hyprctl", "hyprsunset", "temperature", String(temperature)]);
        }
    }

    Process {
        id: reader

        command: ["sh", "-c", "hyprctl hyprsunset gamma; hyprctl hyprsunset temperature"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                const values = text.match(/^\s*(\d+(?:\.\d+)?)\s+(\d+(?:\.\d+)?)\s*$/);
                root.available = values !== null;
                // A change made here in the meantime is newer than what was read.
                if (values === null || writer.running)
                    return;
                root.brightness = writer.brightness = Math.round(Number(values[1]));
                root.temperature = writer.temperature = Math.round(Number(values[2]));
            }
        }
    }

    Process {
        id: writer

        // What hyprsunset was last told.
        property int brightness: -1
        property int temperature: -1

        onExited: Qt.callLater(root.flush)
    }

    // hyprsunset starts alongside the shell, and may not be answering yet.
    Timer {
        interval: 5000
        running: !root.available
        repeat: true
        onTriggered: root.refresh()
    }
}
