pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs
import qs.components
import qs.services

// One notification, as a toast or in the list behind the bell. Click it for
// its default action, swipe it right or press the cross to close it.
Item {
    id: root

    required property var entry
    // A toast that is closed is only hidden; in the list, closing dismisses it.
    property bool toast: false
    readonly property Notification notification: entry.notification
    readonly property var buttons: notification.actions.filter(action => action.identifier !== "default")
    readonly property color tone: entry.critical ? Theme.critical : Theme.accent
    // A picture the sender attached, or else the sender's icon; empty if neither exists.
    readonly property string picture: {
        let source = notification.image || notification.appIcon;
        // An icon name can arrive already wrapped as a URL. Unwrapped, a name
        // the icon theme lacks comes back empty instead of as a placeholder.
        if (source.startsWith("image://icon/"))
            source = source.slice(13);
        if (source.startsWith("/"))
            return "file://" + source;
        if (source.includes("://"))
            return source;
        return Quickshell.iconPath(source || notification.desktopEntry, true);
    }
    readonly property bool photo: picture !== "" && !picture.startsWith("image://icon/")

    function close() {
        if (toast)
            Notifs.hide(entry);
        else
            Notifs.dismiss(entry);
    }

    function age() {
        const seconds = Math.max(0, (Time.now.getTime() - entry.time.getTime()) / 1000);
        if (seconds < 60)
            return "now";
        if (seconds < 3600)
            return Math.floor(seconds / 60) + "m";
        if (seconds < 86400)
            return Math.floor(seconds / 3600) + "h";
        return Math.floor(seconds / 86400) + "d";
    }

    implicitWidth: 380
    implicitHeight: content.implicitHeight + 24

    HoverHandler {
        id: hover

        onHoveredChanged: {
            if (root.toast)
                root.entry.held = hovered;
        }
    }

    Rectangle {
        id: face

        width: root.width
        height: root.height
        radius: 14
        color: Theme.raised
        border.width: 1
        border.color: root.entry.critical ? Qt.alpha(Theme.critical, 0.7) : "transparent"
        // Fades as it is swiped away.
        opacity: 1 - Math.min(1, x / width) * 0.8

        StateLayer {
            anchors.fill: parent
            radius: face.radius
            centred: false
            acceptedButtons: Qt.LeftButton
            drag.target: face
            drag.axis: Drag.XAxis
            drag.minimumX: 0
            // With no default action, a click on a toast just puts it away.
            onClicked: {
                if (!Notifs.activate(root.entry) && root.toast)
                    Notifs.hide(root.entry);
            }
            onReleased: {
                if (face.x > face.width / 3)
                    root.close();
                else
                    settle.restart();
            }
        }

        Row {
            id: content

            x: 12
            y: 12
            width: parent.width - 24
            spacing: 12

            Item {
                width: 38
                height: 38

                ClippingRectangle {
                    anchors.fill: parent
                    visible: root.picture !== ""
                    radius: root.photo ? 9 : 0
                    color: "transparent"

                    Image {
                        anchors.fill: parent
                        source: root.picture
                        sourceSize.width: 76
                        sourceSize.height: 76
                        fillMode: root.photo ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                        asynchronous: true
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    visible: root.picture === ""
                    radius: width / 2
                    color: Qt.alpha(root.tone, 0.16)

                    Icon {
                        anchors.fill: parent
                        glyph: root.notification.hints["x-workbench-event"] ? "\u{f00f0}" : "\u{f009a}"
                        size: 17
                        color: root.tone
                    }
                }
            }

            Column {
                width: parent.width - 38 - parent.spacing
                spacing: 2

                Item {
                    width: parent.width
                    height: 16

                    Caption {
                        anchors.left: parent.left
                        anchors.right: when.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        text: (root.notification.appName || "Notification").toUpperCase()
                        color: root.entry.critical ? Theme.critical : Theme.muted
                    }

                    // Gives way to the cross while the pointer is on the card.
                    Text {
                        id: when

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        opacity: hover.hovered ? 0 : 1
                        text: root.age()
                        color: Theme.muted
                        font.family: Theme.mono
                        font.pixelSize: 11
                    }
                }

                Text {
                    width: parent.width
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: root.notification.summary
                    color: Theme.foreground
                    font.family: Theme.serif
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                }

                Text {
                    width: parent.width
                    visible: text !== ""
                    wrapMode: Text.Wrap
                    maximumLineCount: root.toast ? 3 : 6
                    elide: Text.ElideRight
                    textFormat: Text.StyledText
                    text: root.notification.body.replace(/\n/g, "<br/>")
                    color: Qt.alpha(Theme.foreground, 0.82)
                    linkColor: Theme.accent
                    font.family: Theme.serif
                    font.pixelSize: 13
                    onLinkActivated: link => Qt.openUrlExternally(link)
                }

                Flow {
                    width: parent.width
                    visible: root.buttons.length > 0
                    topPadding: 6
                    spacing: 6

                    Repeater {
                        model: root.buttons

                        Rectangle {
                            id: pill

                            required property NotificationAction modelData

                            width: label.implicitWidth + 20
                            height: 26
                            radius: 9
                            color: Theme.raised
                            border.width: 1
                            border.color: Theme.outline

                            StateLayer {
                                anchors.fill: parent
                                radius: pill.radius
                                centred: false
                                acceptedButtons: Qt.LeftButton
                                onClicked: pill.modelData.invoke()
                            }

                            Text {
                                id: label

                                anchors.centerIn: parent
                                text: pill.modelData.text
                                color: Theme.foreground
                                font.family: Theme.serif
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }
        }

        PanelButton {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 7
            size: 22
            opacity: hover.hovered ? 1 : 0
            glyph: "\u{f0156}"
            onClicked: root.close()
        }
    }

    Anim {
        id: settle

        target: face
        property: "x"
        to: 0
        duration: Theme.spatialFastDuration
        easing.bezierCurve: Theme.spatialFast
    }
}
