pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs
import qs.components

Flow {
    id: root

    required property var ctx

    visible: SystemTray.items.values.length > 0

    Repeater {
        model: SystemTray.items

        Item {
            id: entry

            required property SystemTrayItem modelData

            width: 30
            height: 28

            StateLayer {
                anchors.centerIn: parent
                width: 28
                height: 28
                onContainsMouseChanged: {
                    if (containsMouse)
                        root.ctx.request("", entry);
                }
                onClicked: event => {
                    const item = entry.modelData;
                    if (event.button === Qt.LeftButton && !item.onlyMenu) {
                        item.activate();
                    } else if (event.button === Qt.MiddleButton) {
                        item.secondaryActivate();
                    } else if (item.hasMenu) {
                        const point = entry.mapToItem(null, entry.width, 0);
                        item.display(root.ctx.window, point.x, point.y);
                    }
                }
            }

            IconImage {
                anchors.centerIn: parent
                implicitSize: Theme.iconSize
                source: entry.modelData.icon
            }
        }
    }
}
