pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.components
import qs.services

// Occupied workspaces as a column of numbers. A pill follows the active one,
// stretching in the direction it travels; a workspace that changed out of view
// is flagged until it is visited.
Flickable {
    id: root

    required property var ctx
    required property real maxHeight
    readonly property int cell: Math.max(24, Math.min(28, Math.floor(maxHeight / Math.max(1, cells.count))))
    readonly property int activeIndex: Workspaces.list.indexOf(Workspaces.active)
    readonly property int activeY: Math.max(0, activeIndex) * cell
    // Both follow the active cell; the leading edge arrives first.
    property real lead: activeY
    property real trail: activeY

    implicitWidth: Theme.barWidth
    implicitHeight: Math.min(contentHeight, Math.max(1, Math.floor(maxHeight / cell)) * cell)
    contentWidth: width
    contentHeight: cell * cells.count
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick

    // Keep a whole row in view when the active workspace changes or media
    // controls appear. The rest of the list can be scrolled on small screens.
    function revealActive() {
        const target = Math.max(activeY + cell - height, Math.min(contentY, activeY));
        contentY = Math.max(0, Math.min(contentHeight - height, target));
    }

    onActiveYChanged: Qt.callLater(revealActive)
    onHeightChanged: Qt.callLater(revealActive)
    onContentHeightChanged: Qt.callLater(revealActive)

    Behavior on lead {
        Anim {
            duration: Theme.duration(220)
            easing.bezierCurve: Theme.decelerate
        }
    }

    Behavior on trail {
        Anim {
            duration: Theme.duration(480)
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
        opacity: root.activeIndex >= 0 ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.effectsDuration
            }
        }
    }

    // A small scroll indicator when the top or bottom rows are clipped.
    Rectangle {
        visible: root.contentHeight > root.height
        x: root.width - width - 3
        y: root.contentY + root.visibleArea.yPosition * root.height
        width: 2
        height: root.visibleArea.heightRatio * root.height
        radius: 1
        color: Theme.outline
    }

    Column {
        width: parent.width

        Repeater {
            id: cells

            model: Workspaces.list

            Item {
                id: cell

                required property int modelData
                readonly property bool isActive: Workspaces.active === modelData
                readonly property bool flagged: !isActive && Workspaces.dirty.includes(modelData)

                width: root.width
                height: root.cell

                StateLayer {
                    anchors.centerIn: parent
                    width: root.cell
                    height: root.cell
                    acceptedButtons: Qt.LeftButton
                    onContainsMouseChanged: {
                        if (containsMouse)
                            root.ctx.request("", cell);
                    }
                    onClicked: Workspaces.focus(cell.modelData)
                }

                Text {
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: cell.modelData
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
