import QtQuick
import qs

ColorAnimation {
    duration: Theme.effectsDuration
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Theme.standard
}
