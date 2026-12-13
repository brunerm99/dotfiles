import QtQuick
import qs
import qs.components

// One adjustable level in a popout: an icon, a slider, and the value in words.
Item {
    id: root

    // Where the knob sits, from 0 to 1.
    property real value: 0
    property string glyph
    property string readout
    property color tint: Theme.active
    // Greyed, as a muted device is. The slider still works.
    property bool dim: false
    // Whether the icon is a button (a mute switch) rather than a label.
    property bool toggles: false
    // How far one notch of the scroll wheel moves the knob.
    property real step: 0.05

    signal moved(real value)
    signal toggled

    implicitWidth: 270
    implicitHeight: 28

    PanelButton {
        id: icon

        anchors.verticalCenter: parent.verticalCenter
        enabled: root.toggles
        glyph: root.glyph
        color: root.dim ? Theme.muted : Theme.foreground
        onClicked: root.toggled()
    }

    Item {
        id: slider

        // The value that puts the knob's centre under the pointer.
        function at(x) {
            return Math.max(0, Math.min(1, (x - knob.width / 2) / (width - knob.width)));
        }

        anchors.left: icon.right
        anchors.leftMargin: 8
        anchors.right: label.left
        anchors.rightMargin: 8
        height: parent.height

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 6
            radius: 3
            color: Theme.raised

            Rectangle {
                width: knob.x + knob.width / 2
                height: parent.height
                radius: 3
                color: root.dim ? Theme.muted : root.tint

                Behavior on color {
                    CAnim {}
                }
            }
        }

        Rectangle {
            id: knob

            x: (parent.width - width) * Math.max(0, Math.min(1, root.value))
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            radius: 8
            color: Theme.foreground
            border.width: 2
            border.color: Theme.background
            scale: area.pressed ? 1.2 : 1

            Behavior on scale {
                Anim {
                    duration: Theme.spatialFastDuration
                    easing.bezierCurve: Theme.spatialFast
                }
            }
        }

        MouseArea {
            id: area

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onPressed: event => root.moved(slider.at(event.x))
            onPositionChanged: event => {
                if (pressed)
                    root.moved(slider.at(event.x));
            }
            onWheel: event => root.moved(Math.max(0, Math.min(1, root.value + (event.angleDelta.y > 0 ? root.step : -root.step))))
        }
    }

    Text {
        id: label

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 48
        horizontalAlignment: Text.AlignRight
        text: root.readout
        color: root.dim ? Theme.muted : Theme.foreground
        font.family: Theme.mono
        font.pixelSize: 14
    }
}
