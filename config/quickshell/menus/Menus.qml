pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs
import qs.components
import qs.services

// The keyboard menus: the application launcher, the power menu, the symbol
// picker and the clipboard's history. One shows at a time, on a card over the screen in use, and has the
// keyboard to itself until it is put away.
Scope {
    id: root

    Connections {
        target: Shell

        function onMenuChanged() {
            if (Shell.menu === "") {
                win.visible = false;
                return;
            }
            if (win.visible)
                return;
            // On the screen in use, which stays the one while the menu is up.
            const focused = Hyprland.focusedMonitor;
            for (const screen of Quickshell.screens)
                if (focused && screen.name === focused.name)
                    win.screen = screen;
            card.scale = 0.97;
            win.visible = true;
            arrive.restart();
        }
    }

    PanelWindow {
        id: win

        visible: false
        color: "transparent"
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "workbench-menu"
        // Over everything, a window in full screen included.
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        // The desktop, dimmed. A click on it puts the menu away.
        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(Theme.foreground, 0.22)

            MouseArea {
                anchors.fill: parent
                onClicked: Shell.menu = ""
            }
        }

        Item {
            id: card

            readonly property int pad: 12

            // Over the middle of the desktop, which the bar pushes a little
            // off the middle of the screen. A list hangs from a fixed top, so
            // that it can grow and shrink without moving what is being typed;
            // and a menu that opens out to one side is placed by the width it
            // keeps, for the same reason.
            readonly property real steady: (content.item?.steadyWidth ?? content.item?.implicitWidth ?? 0) + pad * 2

            x: Math.round(Theme.barWidth + (win.width - Theme.barWidth - Theme.border - steady) / 2)
            y: Math.round(content.item?.centred ? (win.height - height) / 2 : win.height * 0.2)
            width: (content.item?.implicitWidth ?? 0) + pad * 2
            height: (content.item?.implicitHeight ?? 0) + pad * 2
            transformOrigin: Item.Top

            // Drawn solid and faded as one, as the frame is, over a shadow.
            Item {
                anchors.fill: parent
                opacity: Theme.surface.a
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Theme.shadow
                    shadowBlur: 1
                    shadowVerticalOffset: 8
                    blurMax: 40
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.rounding
                    color: Theme.background
                }
            }

            // A click on the card itself goes no further.
            MouseArea {
                anchors.fill: parent
            }

            Loader {
                id: content

                x: card.pad
                y: card.pad
                focus: true
                sourceComponent: ({
                        launcher: launcher,
                        power: power,
                        symbols: symbols,
                        clipboard: clipboard
                    })[Shell.menu] ?? null
            }
        }

        Anim {
            id: arrive

            target: card
            property: "scale"
            to: 1
            duration: 240
            easing.bezierCurve: Theme.decelerate
        }

        Component {
            id: launcher

            Launcher {}
        }

        Component {
            id: power

            PowerMenu {}
        }

        Component {
            id: symbols

            SymbolPicker {}
        }

        Component {
            id: clipboard

            ClipboardMenu {}
        }
    }
}
