import QtQuick
import qs
import qs.components
import qs.services

// Arrows to cycle a window group or a stacked workspace, present only when there is one.
Item {
    id: root

    required property var ctx

    implicitWidth: Theme.barWidth
    implicitHeight: Workspaces.nav ? column.implicitHeight : 0
    opacity: Workspaces.nav ? 1 : 0
    visible: implicitHeight > 0
    clip: true

    Behavior on implicitHeight {
        Anim {}
    }

    Behavior on opacity {
        NumberAnimation {
            duration: Theme.effectsDuration
        }
    }

    Column {
        id: column

        BarButton {
            ctx: root.ctx
            glyph: "\u{f005d}"
            color: Theme.active
            onClicked: Workspaces.cycle("next")
        }

        BarButton {
            ctx: root.ctx
            glyph: "\u{f0045}"
            color: Theme.active
            onClicked: Workspaces.cycle("previous")
        }
    }
}
