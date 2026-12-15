pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string state: "Unknown"
    property bool connected: false
    property var me: null
    property var peers: []
    readonly property int online: peers.filter(peer => peer.online).length

    function refresh() {
        probe.running = true;
    }

    function ipv4(addresses) {
        return (addresses ?? []).find(address => address.includes(".")) ?? "";
    }

    function describe(node) {
        const dns = (node.DNSName ?? "").replace(/\.$/, "");
        return {
            name: node.HostName || dns.split(".")[0] || "Unknown",
            dns: dns,
            ip: ipv4(node.TailscaleIPs),
            os: (node.OS ?? "").toLowerCase(),
            online: !!node.Online,
            lastSeen: node.LastSeen ?? "",
            // TaildropTarget is an enum. Other nonzero values include offline peers.
            canSend: node.TaildropTarget === 1 && !node.NoFileSharingReason
        };
    }

    function parse(text) {
        try {
            const raw = JSON.parse(text);
            state = raw.BackendState ?? "Unknown";
            connected = state === "Running";
            me = raw.Self ? describe(raw.Self) : null;
            const nodes = connected ? Object.values(raw.Peer ?? {}).map(describe) : [];
            nodes.sort((a, b) => (b.online - a.online) || a.name.localeCompare(b.name));
            peers = nodes;
        } catch (error) {
            state = "Unavailable";
            connected = false;
            me = null;
            peers = [];
        }
    }

    Process {
        id: probe

        command: ["tailscale", "status", "--json"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
}
