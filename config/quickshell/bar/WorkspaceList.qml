pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.components
import qs.services

// Occupied workspaces as a column of numbers. A pill follows the active one,
// stretching in the direction it travels; a workspace that changed out of view
// is flagged until it is visited.
Item {
    id: root

    required property var ctx

    readonly property int cell: 28
    readonly property Item activeItem: Workspaces.active >= 1 && Workspaces.active <= 20 ? cells.itemAt(Workspaces.active - 1) : null
    // Both follow the active cell; the leading edge arrives first.
    property real lead: activeItem?.y ?? 0
    property real trail: activeItem?.y ?? 0

    implicitWidth: Theme.barWidth
    implicitHeight: column.implicitHeight

    Behavior on lead {
        Anim {
            duration: 220
            easing.bezierCurve: Theme.decelerate
        }
    }

    Behavior on trail {
        Anim {
            duration: 480
            easing.bezierCurve: Theme.emphasized
        }
    }

    Rectangle {
        x: (root.width - width) / 2
        y: Math.min(root.lead, root.trail)
        width: root.cell
        height: Math.abs(root.lead - root.trail) + root.cell
        radius: width / 2
        color: Theme.active
        opacity: root.activeItem ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.effectsDuration
            }
        }
    }

    Column {
        id: column

        width: parent.width

        Repeater {
            id: cells

            model: 20

            Item {
                id: cell

                required property int index
                readonly property int number: index + 1
                readonly property bool present: Workspaces.list.includes(number) || isActive
                readonly property bool isActive: Workspaces.active === number
                readonly property bool flagged: !isActive && Workspaces.dirty.includes(number)

                width: root.width
                height: present ? root.cell : 0
                opacity: present ? 1 : 0
                scale: present ? 1 : 0.4
                visible: height > 0

                Behavior on height {
                    Anim {
                        easing.bezierCurve: Theme.emphasized
                        duration: 400
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.effectsDuration
                    }
                }

                Behavior on scale {
                    Anim {}
                }

                StateLayer {
                    anchors.centerIn: parent
                    width: root.cell
                    height: root.cell
                    acceptedButtons: Qt.LeftButton
                    onContainsMouseChanged: {
                        if (containsMouse)
                            root.ctx.request("", cell);
                    }
                    onClicked: Workspaces.focus(cell.number)
                }

                Text {
                    anchors.centerIn: parent
                    text: cell.number
                    color: cell.isActive ? Theme.background : cell.flagged ? Theme.warning : Theme.muted
                    font.family: Theme.mono
                    font.pixelSize: 14
                    font.weight: cell.isActive || cell.flagged ? Font.DemiBold : Font.Normal

                    Behavior on color {
                        CAnim {}
                    }
                }

                // The flag: a small mark beside the number.
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    x: parent.width - 9
                    width: 4
                    height: 4
                    radius: 2
                    color: Theme.warning
                    scale: cell.flagged ? 1 : 0

                    Behavior on scale {
                        Anim {
                            duration: Theme.spatialFastDuration
                            easing.bezierCurve: Theme.spatialFast
                        }
                    }
                }
            }
        }
    }
}
