pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import qs
import qs.components
import qs.services

// The sidebar: workspaces on top, the clock in the middle, and at the bottom
// whatever is playing, then the status icons.
Item {
    id: root

    required property var ctx

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property bool btOn: Bluetooth.adapters.values.some(adapter => adapter.enabled)
    readonly property int btConnected: Bluetooth.devices.values.filter(device => device.connected).length

    function run(command) {
        Quickshell.execDetached(command);
    }

    // The bar item a popout hangs off, for popouts opened without a hover.
    function anchorFor(name) {
        return ({
                time: clock,
                world: globe,
                media: media,
                notifications: bell,
                volume: volumeButton,
                idle: caffeineButton,
                display: displayButton,
                system: systemButton,
                battery: batteryButton,
                bluetooth: bluetoothButton,
                wifi: networkButton,
                tailscale: tailscaleMark
            })[name] ?? null;
    }

    PwObjectTracker {
        objects: [root.sink]
    }

    HoverHandler {
        onHoveredChanged: {
            if (!hovered)
                root.ctx.leaveBar();
        }
    }

    Column {
        id: workspaces

        anchors.top: parent.top
        anchors.topMargin: Theme.border + 8
        width: parent.width
        spacing: 6

        WorkspaceList {
            maxHeight: Math.max(28, status.y - dateTime.height - workspaces.y - groupNav.height - 22)
            ctx: root.ctx
        }

        GroupNav {
            id: groupNav
            ctx: root.ctx
        }
    }

    // The date and time, with the world clock under it. Centred on the bar,
    // unless the workspaces or the status icons need the room.
    Column {
        id: dateTime
        y: Math.round(Math.max(workspaces.y + workspaces.height + 8, Math.min(status.y - height - 8, (root.height - height) / 2)))
        width: parent.width
        spacing: 2

        Clock {
            id: clock

            ctx: root.ctx
        }

        BarButton {
            id: globe

            ctx: root.ctx
            popout: "world"
            glyph: "\u{f01e7}"
            onClicked: root.ctx.toggle("world", globe)
        }
    }

    Column {
        id: status

        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.border + 6
        width: parent.width
        spacing: 1

        MediaStrip {
            id: media

            ctx: root.ctx
        }

        // Hover or click for the list; right-click for do not disturb.
        BarButton {
            id: bell

            ctx: root.ctx
            popout: "notifications"
            glyph: Notifs.dnd ? "\u{f009b}" : Notifs.count > 0 ? "\u{f116b}" : "\u{f009c}"
            color: Notifs.dnd ? Theme.muted : Notifs.count > 0 ? Theme.accent : Theme.foreground
            onClicked: root.ctx.toggle("notifications", bell)
            onRightClicked: Notifs.toggleDnd()
        }

        BarButton {
            id: volumeButton

            ctx: root.ctx
            popout: "volume"
            glyph: root.muted ? "\u{f075f}" : root.volume < 0.34 ? "\u{f057f}" : root.volume < 0.67 ? "\u{f0580}" : "\u{f057e}"
            color: root.muted ? Theme.muted : Theme.foreground
            onClicked: {
                if (root.sink?.audio)
                    root.sink.audio.muted = !root.muted;
            }
            onRightClicked: {
                root.ctx.close();
                root.run(["omarchy", "shell", "shell", "summon", "omarchy.audio"]);
            }
            onScrolled: steps => {
                if (root.sink?.audio)
                    root.sink.audio.volume = Math.max(0, Math.min(1, root.volume + steps * 0.05));
            }
        }

        // Click to keep the desk awake; what idling does is in the popout.
        BarButton {
            id: caffeineButton

            ctx: root.ctx
            popout: "idle"
            glyph: Caffeine.on ? "\u{f0176}" : "\u{f06ca}"
            color: Caffeine.on ? Theme.accent : Theme.foreground
            onClicked: Caffeine.toggle()
        }

        // Scroll for brightness, click for the night light; the rest is in the popout.
        BarButton {
            id: displayButton

            ctx: root.ctx
            popout: "display"
            glyph: "\u{f05a8}"
            onClicked: Display.toggleNight()
            onScrolled: steps => Display.stepBrightness(root.ctx.window.screen.name, steps)
        }

        BarButton {
            id: systemButton

            ctx: root.ctx
            popout: "system"
            glyph: "\u{f0127}"
            onClicked: root.run(["omarchy", "launch", "tui", "btop"])
        }

        BatteryButton {
            id: batteryButton
            ctx: root.ctx
        }

        BarButton {
            id: bluetoothButton

            ctx: root.ctx
            popout: "bluetooth"
            glyph: !root.btOn ? "\u{f00b2}" : root.btConnected > 0 ? "\u{f00b1}" : "\u{f00af}"
            color: root.btOn ? Theme.foreground : Theme.muted
            onClicked: {
                root.ctx.close();
                root.run(["omarchy", "shell", "shell", "summon", "omarchy.bluetooth"]);
            }
        }

        BarButton {
            id: networkButton

            ctx: root.ctx
            popout: "wifi"
            glyph: Net.kind === "wifi" ? "\u{f05a9}" : Net.kind === "ethernet" ? "\u{f0200}" : "\u{f05aa}"
            color: Net.kind === "none" ? Theme.muted : Theme.foreground
            onClicked: root.run(["ghostty", "--class=org.marchall.nmtui", "--title=nmtui", "-e", "nmtui"])
        }

        TailscaleMark {
            id: tailscaleMark

            ctx: root.ctx
        }
    }
}
