pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking

// The network as NetworkManager sees it: the Wi-Fi adapter with the networks
// in range, and a wired link if one is up.
Singleton {
    id: root

    readonly property WifiDevice wifi: Networking.devices.values.find(device => device.type === DeviceType.Wifi) ?? null
    readonly property WiredDevice wired: Networking.devices.values.find(device => device.type === DeviceType.Wired && device.connected) ?? null
    readonly property bool wifiOn: Networking.wifiEnabled
    // The one in use first, then saved ones, then by signal. Until the adapter
    // scans, which the Wi-Fi popout asks for while it is open, only the one in
    // use is known. Signal is compared in bars so the order does not keep shifting.
    readonly property var networks: (wifi?.networks.values ?? []).filter(network => network.name !== "").sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (bars(b) - bars(a)) || a.name.localeCompare(b.name))
    readonly property WifiNetwork active: networks.find(network => network.connected) ?? null
    // "ethernet", "wifi" or "none"
    readonly property string kind: wired ? "ethernet" : active ? "wifi" : "none"

    readonly property var fans: ["\u{f091f}", "\u{f0922}", "\u{f0925}", "\u{f0928}"]
    readonly property var lockedFans: ["\u{f0921}", "\u{f0924}", "\u{f0927}", "\u{f092a}"]

    // Signal strength as one to four bars.
    function bars(network) {
        return Math.max(1, Math.min(4, Math.ceil(network.signalStrength * 4)));
    }

    function open(network) {
        return network.security === WifiSecurityType.Open || network.security === WifiSecurityType.Owe;
    }

    // A signal fan, padlocked if joining would need a password.
    function glyph(network) {
        return (network.known || open(network) ? fans : lockedFans)[bars(network) - 1];
    }

    function setWifi(on) {
        Networking.wifiEnabled = on;
    }

    // With no password, joins an open network or one whose password is saved.
    function join(network, password) {
        if (password !== "")
            network.connectWithPsk(password);
        else
            network.connect();
    }

    function leave(network) {
        network.disconnect();
    }
}
