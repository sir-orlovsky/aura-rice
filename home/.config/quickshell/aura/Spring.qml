import QtQuick
import "springs.js" as Springs

// Stands in for Qt's own spring: the same bounce, but at the full speed of the monitor.
NumberAnimation {
    property real spring: 4
    property real damping: .4
    property real epsilon: 0       // only so that both can be written the same way
    duration: Springs.of(spring, damping).time
    easing { type: Easing.OutBack; overshoot: Springs.of(spring, damping).over }
}
