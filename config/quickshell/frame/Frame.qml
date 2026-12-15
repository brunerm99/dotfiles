pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs
import qs.bar
import qs.popouts
import qs.services

// One screen: a full-size transparent layer that draws the frame, the sidebar and
// the popout as a single surface, plus thin windows that reserve their space.
Scope {
    id: root

    required property var modelData

    Reserve {
        screen: root.modelData
        anchors.left: true
        exclusiveZone: Theme.barWidth
    }

    Reserve {
        screen: root.modelData
        anchors.top: true
    }

    Reserve {
        screen: root.modelData
        anchors.right: true
    }

    Reserve {
        screen: root.modelData
        anchors.bottom: true
    }

    PanelWindow {
        id: win

        screen: root.modelData
        color: "transparent"
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "workbench-shell"
        WlrLayershell.layer: WlrLayer.Top
        // A pinned popout may take the keyboard; the focus grab below hands it over.
        // (Exclusive focus would make Hyprland drop that grab.)
        WlrLayershell.keyboardFocus: ctx.pinned ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        // Only the bar, an open popout and the toasts take input; the rest passes through.
        mask: Region {
            item: bar

            Region {
                item: popouts
            }

            Region {
                item: toasts
            }
        }

        Context {
            id: ctx

            window: win
        }

        // Popouts opened from a keybind appear on the focused monitor.
        Connections {
            target: Shell

            function onPopout(name) {
                if (Hyprland.focusedMonitor && Hyprland.focusedMonitor.name !== root.modelData.name)
                    return;
                const item = bar.anchorFor(name);
                if (item)
                    ctx.toggle(name, item);
            }

            function onShow(name) {
                if (Hyprland.focusedMonitor && Hyprland.focusedMonitor.name !== root.modelData.name)
                    return;
                const item = bar.anchorFor(name);
                if (item && !(ctx.pinned && ctx.current === name))
                    ctx.toggle(name, item);
            }

            function onDismiss() {
                ctx.close();
            }
        }

        // Escape closes a pinned popout when no field has taken the key.
        Item {
            focus: true
            Keys.onEscapePressed: ctx.close()
        }

        // A pinned popout holds focus until a click lands outside it.
        HyprlandFocusGrab {
            active: ctx.pinned
            windows: [win]
            onCleared: ctx.close()
        }

        // Everything drawn, in one item.
        Item {
            id: scene

            anchors.fill: parent

            // Drawn solid and faded as one layer, so that pieces which overlap
            // do not show through each other.
            Item {
                anchors.fill: parent
                opacity: Theme.surface.a
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Theme.shadow
                    shadowBlur: 0.7
                    blurMax: 24
                }

                Shape {
                    id: shape

                    // The desktop cut-out.
                    readonly property real cx: Theme.barWidth
                    readonly property real cy: Theme.border
                    readonly property real cw: width - Theme.barWidth - Theme.border
                    readonly property real ch: height - Theme.border * 2
                    readonly property real r: Theme.rounding
                    // The popout, which pushes the cut-out's bar edge inwards.
                    readonly property real pw: Math.max(0, popouts.width)
                    readonly property real py: popouts.y
                    readonly property real ph: popouts.height
                    readonly property real ear: Math.min(Theme.rounding, pw / 2)
                    readonly property real pr: Math.min(Theme.rounding, pw / 2, ph / 2)
                    // The toasts, which fill the cut-out's top-right corner.
                    readonly property real tx: toasts.x
                    readonly property real tb: toasts.y + toasts.height
                    readonly property real tr: Math.min(Theme.rounding, toasts.height / 2)

                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer

                    // Down the right border, back along the toasts' bottom edge and
                    // up their left side, with an ear where each meets the border.
                    ShapePath {
                        fillColor: Theme.background
                        strokeWidth: -1

                        startX: shape.tx - shape.tr
                        startY: shape.cy

                        PathLine { x: shape.cx + shape.cw; y: shape.cy }
                        PathLine { x: shape.cx + shape.cw; y: shape.tb + shape.tr }
                        PathArc { x: shape.cx + shape.cw - shape.tr; y: shape.tb; radiusX: shape.tr; radiusY: shape.tr; direction: PathArc.Counterclockwise }
                        PathLine { x: shape.tx + shape.tr; y: shape.tb }
                        PathArc { x: shape.tx; y: shape.tb - shape.tr; radiusX: shape.tr; radiusY: shape.tr }
                        PathLine { x: shape.tx; y: shape.cy + shape.tr }
                        PathArc { x: shape.tx - shape.tr; y: shape.cy; radiusX: shape.tr; radiusY: shape.tr; direction: PathArc.Counterclockwise }
                    }

                    ShapePath {
                        fillColor: Theme.background
                        strokeWidth: -1
                        fillRule: ShapePath.OddEvenFill

                        startX: 0
                        startY: 0

                        PathLine { x: shape.width; y: 0 }
                        PathLine { x: shape.width; y: shape.height }
                        PathLine { x: 0; y: shape.height }
                        PathLine { x: 0; y: 0 }

                        // The hole, clockwise from its top-left corner.
                        PathMove { x: shape.cx + shape.r; y: shape.cy }
                        PathLine { x: shape.cx + shape.cw - shape.r; y: shape.cy }
                        PathArc { x: shape.cx + shape.cw; y: shape.cy + shape.r; radiusX: shape.r; radiusY: shape.r }
                        PathLine { x: shape.cx + shape.cw; y: shape.cy + shape.ch - shape.r }
                        PathArc { x: shape.cx + shape.cw - shape.r; y: shape.cy + shape.ch; radiusX: shape.r; radiusY: shape.r }
                        PathLine { x: shape.cx + shape.r; y: shape.cy + shape.ch }
                        PathArc { x: shape.cx; y: shape.cy + shape.ch - shape.r; radiusX: shape.r; radiusY: shape.r }
                        // Up the bar edge, round the popout.
                        PathLine { x: shape.cx; y: shape.py + shape.ph + shape.ear }
                        PathArc { x: shape.cx + shape.ear; y: shape.py + shape.ph; radiusX: shape.ear; radiusY: shape.ear }
                        PathLine { x: shape.cx + shape.pw - shape.pr; y: shape.py + shape.ph }
                        PathArc { x: shape.cx + shape.pw; y: shape.py + shape.ph - shape.pr; radiusX: shape.pr; radiusY: shape.pr; direction: PathArc.Counterclockwise }
                        PathLine { x: shape.cx + shape.pw; y: shape.py + shape.pr }
                        PathArc { x: shape.cx + shape.pw - shape.pr; y: shape.py; radiusX: shape.pr; radiusY: shape.pr; direction: PathArc.Counterclockwise }
                        PathLine { x: shape.cx + shape.ear; y: shape.py }
                        PathArc { x: shape.cx; y: shape.py - shape.ear; radiusX: shape.ear; radiusY: shape.ear }
                        PathLine { x: shape.cx; y: shape.cy + shape.r }
                        PathArc { x: shape.cx + shape.r; y: shape.cy; radiusX: shape.r; radiusY: shape.r }
                    }
                }
            }

            Bar {
                id: bar

                ctx: ctx
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Theme.barWidth
            }

            Popouts {
                id: popouts

                ctx: ctx
                x: Theme.barWidth
                // Clear of the frame's corners, with room for the ears.
                minY: Theme.border + Theme.rounding * 2
                maxY: win.height - Theme.border - Theme.rounding * 2
            }

            Toasts {
                id: toasts

                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: Theme.border
                anchors.rightMargin: Theme.border
            }
        }
    }

    component Reserve: PanelWindow {
        color: "transparent"
        exclusiveZone: Theme.border
        implicitWidth: 1
        implicitHeight: 1
        WlrLayershell.namespace: "workbench-reserve"

        mask: Region {}
    }
}
