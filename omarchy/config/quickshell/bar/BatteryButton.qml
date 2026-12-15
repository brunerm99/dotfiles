import QtQuick
import Quickshell.Services.UPower
import qs
import qs.components

BarButton {
    id: root

    readonly property var battery: UPower.displayDevice
    readonly property real level: battery?.percentage ?? 0
    readonly property bool charging: battery?.state === UPowerDeviceState.Charging
    readonly property int index: Math.max(0, Math.min(9, Math.ceil(level * 10) - 1))
    readonly property var plainIcons: ["󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"]
    readonly property var chargingIcons: ["󰢜", "󰂆", "󰂇", "󰂈", "󰢝", "󰂉", "󰢞", "󰂊", "󰂋", "󰂅"]

    visible: battery?.isPresent ?? false
    popout: "battery"
    glyph: (charging ? chargingIcons : plainIcons)[index]
    color: !UPower.onBattery ? Theme.good : level <= 0.1 ? Theme.critical : level <= 0.2 ? Theme.warning : Theme.foreground
    onClicked: ctx.toggle(popout, root)
}
