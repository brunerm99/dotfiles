pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.components
import qs.services

// New notifications, stacked in the frame's top-right corner. The frame draws
// the surface behind them, sized to this item.
Item {
    id: root

    readonly property int pad: 10

    width: 380 + pad * 2
    height: list.count > 0 ? list.contentHeight + pad * 2 : 0
    clip: true

    // No overshoot here: on the way to nothing it would dip below zero.
    Behavior on height {
        Anim {
            duration: Theme.spatialFastDuration
            easing.bezierCurve: Theme.emphasized
        }
    }

    ListView {
        id: list

        x: root.pad
        y: root.pad
        width: parent.width - root.pad * 2
        height: contentHeight
        interactive: false
        spacing: 8

        model: ScriptModel {
            values: Notifs.toasts
        }

        delegate: NotificationCard {
            required property var modelData

            width: list.width
            entry: modelData
            toast: true
        }

        add: Transition {
            Anim {
                property: "x"
                from: list.width
                to: 0
            }

            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: Theme.effectsDuration
            }
        }

        remove: Transition {
            NumberAnimation {
                property: "x"
                to: list.width
                duration: 220
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.accelerate
            }

            NumberAnimation {
                property: "opacity"
                to: 0
                duration: 220
            }
        }

        // A toast pushed down while it is still arriving has its arrival cut
        // short, so this also finishes the slide and the fade.
        displaced: Transition {
            Anim {
                property: "y"
                duration: Theme.spatialFastDuration
            }

            Anim {
                property: "x"
                to: 0
                duration: Theme.spatialFastDuration
            }

            NumberAnimation {
                property: "opacity"
                to: 1
                duration: Theme.effectsDuration
            }
        }
    }
}
