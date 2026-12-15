pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs

Column {
    id: root

    required property var ctx

    readonly property var battery: UPower.displayDevice
    readonly property bool charging: battery?.state === UPowerDeviceState.Charging
    readonly property bool full: battery?.state === UPowerDeviceState.FullyCharged && battery.percentage >= 0.99
    readonly property real rate: Math.abs(battery?.changeRate ?? 0)
    readonly property int minutes: Math.round((charging ? battery?.timeToFull ?? 0 : battery?.timeToEmpty ?? 0) / 60)
    readonly property string estimate: (minutes >= 60 ? Math.floor(minutes / 60) + "h " : "") + minutes % 60 + "m"

    width: 270
    spacing: 10

    Caption {
        text: "BATTERY"
    }

    Text {
        text: Math.round((root.battery?.percentage ?? 0) * 100) + "% · " + (root.full ? "Fully charged" : root.charging ? "Charging" : UPower.onBattery ? "On battery" : "Plugged in")
        color: Theme.foreground
        font.family: Theme.serif
        font.pixelSize: 17
        font.weight: Font.DemiBold
    }

    Text {
        visible: !root.full && (root.charging || UPower.onBattery) && text !== ""
        text: [root.minutes > 0 ? root.estimate + (root.charging ? " to full" : " remaining") : "", root.rate > 0 ? root.rate.toFixed(1) + " W" : ""].filter(Boolean).join(" · ")
        color: Theme.muted
        font.family: Theme.mono
        font.pixelSize: 12
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.outline
    }

    Caption {
        text: UPower.onBattery ? "PROFILE ON BATTERY" : "PROFILE ON AC"
    }

    // Remember the profile separately for each power source, just like Omarchy.
    Repeater {
        model: [
            { label: "Power saver", key: "power-saver", profile: PowerProfile.PowerSaver, glyph: "󰌪" },
            { label: "Balanced", key: "balanced", profile: PowerProfile.Balanced, glyph: "󰊚" },
            { label: "Performance", key: "performance", profile: PowerProfile.Performance, glyph: "󰓅" }
        ]

        ChoiceRow {
            required property var modelData

            width: root.width
            visible: modelData.profile !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile
            title: modelData.label
            glyph: modelData.glyph
            chosen: PowerProfiles.profile === modelData.profile
            onClicked: Quickshell.execDetached(["omarchy", "powerprofiles", "set", "autodetect", modelData.key])
        }
    }
}
