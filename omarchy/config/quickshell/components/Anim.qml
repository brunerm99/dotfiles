import QtQuick
import qs

// Spatial motion by default: a slight overshoot, as things settle into place.
NumberAnimation {
    duration: Theme.spatialDuration
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Theme.spatial
}
