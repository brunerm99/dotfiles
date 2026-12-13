import QtQuick
import qs

// A Nerd Font glyph centred by its ink, not its advance: these glyphs overflow
// their one-cell advance, so ordinary centring leaves them visibly off.
Item {
    id: root

    property string glyph
    property color color: Theme.foreground
    property real size: Theme.iconSize

    implicitWidth: Theme.slot
    implicitHeight: Theme.slot

    onGlyphChanged: pop.restart()

    Behavior on color {
        CAnim {}
    }

    TextMetrics {
        id: metrics

        font: label.font
        text: root.glyph
    }

    Text {
        id: label

        x: Math.round((root.width - metrics.tightBoundingRect.width) / 2 - metrics.tightBoundingRect.x)
        y: Math.round((root.height - metrics.tightBoundingRect.height) / 2 - baselineOffset - metrics.tightBoundingRect.y)
        text: root.glyph
        color: root.color
        font.family: Theme.glyphs
        font.pixelSize: root.size
    }

    // A changed glyph (a toggle flipping) lands with a small bounce.
    Anim {
        id: pop

        target: root
        property: "scale"
        from: 0.6
        to: 1
        duration: Theme.spatialFastDuration
        easing.bezierCurve: Theme.spatialFast
    }
}
