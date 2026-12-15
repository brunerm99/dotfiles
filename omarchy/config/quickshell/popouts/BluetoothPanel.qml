pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs

// Bluetooth on or off, and the paired devices: click one to connect or
// disconnect it. Omarchy handles pairing and discovery.
Column {
    id: root

    required property var ctx

    readonly property bool present: Bluetooth.adapters.values.length > 0
    readonly property bool on: Bluetooth.adapters.values.some(adapter => adapter.enabled)
    readonly property var devices: known()

    // BlueZ names each device's kind with a freedesktop icon name.
    readonly property var glyphs: ({
            "audio-headset": "\u{f02ce}",
            "audio-headphones": "\u{f02cb}",
            "audio-card": "\u{f04c3}",
            "input-mouse": "\u{f037d}",
            "input-keyboard": "\u{f030c}",
            "input-gaming": "\u{f0297}",
            "phone": "\u{f011c}",
            "computer": "\u{f0322}"
        })

    // One entry per device. With two adapters a device can be paired on both;
    // the entry that is connected, or else the default adapter's, stands for it.
    function known() {
        const byAddress = new Map();
        for (const device of Bluetooth.devices.values) {
            if (!device.paired && !device.connected)
                continue;
            const held = byAddress.get(device.address);
            if (!held || rank(device) > rank(held))
                byAddress.set(device.address, device);
        }
        return [...byAddress.values()].sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name));
    }

    function rank(device) {
        return (device.state !== BluetoothDeviceState.Disconnected ? 2 : 0) + (device.adapter === Bluetooth.defaultAdapter ? 1 : 0);
    }

    function status(device) {
        const parts = [device.state === BluetoothDeviceState.Connecting ? "Connecting…" : device.state === BluetoothDeviceState.Disconnecting ? "Disconnecting…" : device.connected ? "Connected" : "Paired"];
        if (device.connected && device.batteryAvailable)
            parts.push(Math.round(device.battery * 100) + "%");
        // Worth saying only when it is not the adapter everything else uses.
        if (device.adapter && device.adapter !== Bluetooth.defaultAdapter)
            parts.push(device.adapter.adapterId);
        return parts.join(" · ");
    }

    function setPower(on) {
        // The system remembers the rfkill state, not BlueZ's Powered flag.
        Quickshell.execDetached(["omarchy", "bluetooth", "power", on ? "on" : "off"]);
    }

    width: 300
    spacing: 12

    ActionRow {
        width: parent.width
        visible: root.present
        glyph: root.on ? "\u{f00af}" : "\u{f00b2}"
        text: "Bluetooth"
        onClicked: root.setPower(!root.on)

        Toggle {
            on: root.on
        }
    }

    Rectangle {
        width: parent.width
        height: 1
        visible: root.present
        color: Theme.outline
    }

    Column {
        width: parent.width
        spacing: 4

        Caption {
            text: "DEVICES"
        }

        Text {
            textFormat: Text.PlainText
            visible: root.devices.length === 0
            text: root.present ? "No paired devices." : "No Bluetooth adapter."
            color: Theme.muted
            font.family: Theme.serif
            font.pixelSize: 13
        }

        ListView {
            width: parent.width
            height: Math.min(contentHeight, 336)
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            model: ScriptModel {
                values: root.devices
            }

            delegate: ChoiceRow {
                id: row

                required property BluetoothDevice modelData
                readonly property bool busy: modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting

                // Still listed while Bluetooth is off, only greyed: the panel keeps
                // its shape, so the switch stays under the pointer that flipped it.
                enabled: root.on
                width: root.width
                glyph: root.glyphs[modelData.icon] ?? "\u{f00af}"
                title: modelData.name || modelData.deviceName || modelData.address
                detail: root.status(modelData)
                chosen: modelData.connected
                hint: busy ? "" : modelData.connected ? "Disconnect" : "Connect"
                onClicked: {
                    if (!busy)
                        modelData.connected = !modelData.connected;
                }
            }
        }
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.outline
    }

    ActionRow {
        width: parent.width
        text: "Bluetooth settings"
        onClicked: {
            root.ctx.close();
            Quickshell.execDetached(["omarchy", "shell", "shell", "summon", "omarchy.bluetooth"]);
        }
    }
}
