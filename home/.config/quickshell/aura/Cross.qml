import QtQuick

// Two crossed lines, drawn instead of taken from the font: exactly in the middle at any screen scaling.
Item {
    id: root
    property color color: Theme.ink
    property real length: 11.2
    property real line: 1.6
    anchors { centerIn: parent; alignWhenCentered: false }     // no rounding to whole pixels
    width: length; height: length
    Repeater {
        model: [45, -45]
        Rectangle { required property int modelData; anchors { centerIn: parent; alignWhenCentered: false } width: root.length; height: root.line; radius: height / 2; rotation: modelData; color: root.color; antialiasing: true }
    }
}
