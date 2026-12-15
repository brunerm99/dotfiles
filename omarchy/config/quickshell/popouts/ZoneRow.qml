import QtQuick
import qs
import qs.components
import qs.services

// One city: name, how far it is from here, its time, and its day as a strip
// (lit through daytime) with a marker at the moment shown.
Item {
    id: root

    required property var zone
    required property var panel

    readonly property date there: Time.shifted(zone.offset + panel.scrub)
    readonly property int dayShift: Math.floor(there.getTime() / 86400000) - Math.floor(panel.here.getTime() / 86400000)
    readonly property real dayFraction: (there.getUTCHours() * 60 + there.getUTCMinutes()) / 1440
    readonly property string distance: {
        const minutes = zone.offset - Time.localOffset;
        if (minutes === 0)
            return "same time";
        const hours = Math.floor(Math.abs(minutes) / 60);
        const rest = Math.abs(minutes) % 60;
        return (minutes > 0 ? "+" : "−") + hours + (rest ? ":" + Time.pad(rest) : "") + "h";
    }

    height: 58

    HoverHandler {
        id: hover
    }

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: hover.hovered ? Theme.raised : "transparent"

        Behavior on color {
            CAnim {}
        }
    }

    Text {
        textFormat: Text.PlainText
        id: name

        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.right: clock.left
        anchors.rightMargin: 8
        y: 7
        elide: Text.ElideRight
        text: root.zone.label
        color: Theme.foreground
        font.family: Theme.serif
        font.pixelSize: 15
        font.weight: Font.DemiBold
    }

    Text {
        textFormat: Text.PlainText
        anchors.left: name.left
        anchors.top: name.bottom
        text: [root.zone.abbr !== root.zone.label ? root.zone.abbr : "", root.distance, root.dayShift > 0 ? "tomorrow" : root.dayShift < 0 ? "yesterday" : ""].filter(part => part !== "").join(" · ")
        color: Theme.muted
        font.family: Theme.mono
        font.pixelSize: 11
    }

    Text {
        textFormat: Text.PlainText
        id: clock

        anchors.right: remove.left
        anchors.rightMargin: 2
        y: 9
        text: Time.hhmm(root.there)
        color: root.panel.scrub === 0 ? Theme.foreground : Theme.accent
        font.family: Theme.mono
        font.pixelSize: 19

        Behavior on color {
            CAnim {}
        }
    }

    PanelButton {
        id: remove

        anchors.right: parent.right
        anchors.rightMargin: 4
        y: 7
        glyph: "\u{f0156}"
        color: Theme.muted
        opacity: hover.hovered ? 1 : 0
        onClicked: Zones.remove(root.zone.key)

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.effectsDuration
            }
        }
    }

    // Midnight to midnight in this city.
    Rectangle {
        id: strip

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 7
        height: 5
        radius: 2.5

        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop { position: 0; color: Qt.alpha(Theme.foreground, 0.1) }
            GradientStop { position: 0.21; color: Qt.alpha(Theme.foreground, 0.1) }
            GradientStop { position: 0.31; color: Qt.alpha(Theme.active, 0.75) }
            GradientStop { position: 0.69; color: Qt.alpha(Theme.active, 0.75) }
            GradientStop { position: 0.79; color: Qt.alpha(Theme.foreground, 0.1) }
            GradientStop { position: 1; color: Qt.alpha(Theme.foreground, 0.1) }
        }

        Rectangle {
            x: root.dayFraction * strip.width - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 11
            height: 11
            radius: 5.5
            color: Theme.foreground
            border.width: 2
            border.color: Theme.background
        }

        MouseArea {
            anchors.fill: parent
            anchors.margins: -8
            cursorShape: Qt.SizeHorCursor

            function drag(x) {
                const fraction = Math.max(0, Math.min(1, (x - 8) / strip.width));
                const now = Time.shifted(root.zone.offset);
                const minutes = now.getUTCHours() * 60 + now.getUTCMinutes();
                root.panel.scrub = Math.round((fraction * 1440 - minutes) / 5) * 5;
            }

            onPressed: event => {
                root.panel.scrubbing = true;
                drag(event.x);
            }
            onPositionChanged: event => {
                if (pressed)
                    drag(event.x);
            }
            onReleased: root.panel.scrubbing = false
            onCanceled: root.panel.scrubbing = false
        }
    }
}
