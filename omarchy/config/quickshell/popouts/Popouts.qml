pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.components

// The popout that grows out of the bar beside whatever asked for it. It slides
// between bar items and morphs between contents; the frame draws its background.
Item {
    id: root

    required property var ctx
    required property real minY
    required property real maxY

    // What is loaded. It trails ctx.current so the old content can fade out,
    // and stays loaded while the popout collapses.
    property string shown: ""
    readonly property bool open: ctx.current !== ""
    readonly property int pad: 16
    // Where on the bar the popout is centred. Animated separately from the
    // height, and clamped from both, so it never leaves the frame mid-morph.
    property real centre: ctx.anchorY

    width: open && loader.item ? loader.item.width + pad * 2 : 0
    height: loader.item ? Math.min(maxY - minY, loader.item.height + pad * 2) : 0
    y: Math.max(minY, Math.min(maxY - height, centre - height / 2))
    clip: true

    onWidthChanged: {
        if (width <= 0 && !open)
            shown = "";
    }

    // Opening overshoots and settles; closing must not, or the width would go negative.
    Behavior on width {
        Anim {
            duration: root.open ? Theme.spatialDuration : Theme.duration(300)
            easing.bezierCurve: root.open ? Theme.spatial : Theme.emphasized
        }
    }

    // Only while visible: a popout opening somewhere new starts there.
    Behavior on height {
        enabled: root.width > 0

        Anim {}
    }

    Behavior on centre {
        enabled: root.width > 0

        Anim {}
    }

    Connections {
        target: root.ctx

        function onCurrentChanged() {
            const next = root.ctx.current;
            if (next === "")
                return;
            if (!Theme.animate || root.shown === "" || root.width <= 0) {
                swap.stop();
                loader.opacity = 1;
                root.shown = next;
            } else if (root.shown !== next) {
                swap.restart();
            }
        }
    }

    SequentialAnimation {
        id: swap

        NumberAnimation {
            target: loader
            property: "opacity"
            to: 0
            duration: Theme.duration(90)
        }

        ScriptAction {
            script: {
                if (root.ctx.current !== "")
                    root.shown = root.ctx.current;
            }
        }

        NumberAnimation {
            target: loader
            property: "opacity"
            to: 1
            duration: Theme.duration(200)
        }
    }

    HoverHandler {
        onHoveredChanged: root.ctx.popoutHovered = hovered
    }

    // A press that starts in the popout, such as a slider being dragged, holds
    // it open even if the pointer strays outside before the button comes up.
    PointHandler {
        onActiveChanged: root.ctx.held = active
    }

    // Tall device lists and world-clock searches must remain reachable on
    // the laptop's 675 logical pixels, including when a dock is connected.
    Flickable {
        id: viewport
        x: root.pad
        y: root.pad
        width: Math.max(0, root.width - 2 * root.pad)
        height: Math.max(0, root.height - 2 * root.pad)
        contentWidth: width
        contentHeight: loader.height
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Connections {
            target: root
            function onShownChanged() { viewport.contentY = 0; }
        }

        Loader {
            id: loader

            sourceComponent: ({
                    time: time,
                    world: world,
                    media: media,
                    notifications: notifications,
                    volume: volume,
                    idle: idle,
                    display: display,
                    system: system,
                    battery: battery,
                    bluetooth: bluetooth,
                    wifi: wifi,
                    tailscale: tailscale
                })[root.shown] ?? null
        }
    }

    Component {
        id: time

        CalendarPanel {
            ctx: root.ctx
            room: root.maxY - root.minY - root.pad * 2
        }
    }

    Component {
        id: world

        WorldPanel {
            ctx: root.ctx
        }
    }

    Component {
        id: volume

        VolumePanel {
            ctx: root.ctx
        }
    }

    Component {
        id: media

        MediaPanel {
            ctx: root.ctx
        }
    }

    Component {
        id: notifications

        NotificationsPanel {
            ctx: root.ctx
        }
    }

    Component {
        id: idle

        IdlePanel {
            ctx: root.ctx
        }
    }

    Component {
        id: display

        DisplayPanel {
            ctx: root.ctx
        }
    }

    Component {
        id: battery

        BatteryPanel {
            ctx: root.ctx
        }
    }

    Component {
        id: system

        SystemPanel {
            ctx: root.ctx
        }
    }

    Component {
        id: bluetooth

        BluetoothPanel {
            ctx: root.ctx
        }
    }

    Component {
        id: wifi

        WifiPanel {
            ctx: root.ctx
        }
    }

    Component {
        id: tailscale

        TailscalePanel {
            ctx: root.ctx
        }
    }
}
