import QtQuick

// A round target: a soft tile under the pointer and a small press.
Rectangle {
    id: root
    property alias sym: icon.name
    property alias size: icon.size
    property color tint: Theme.ink
    property bool on: false
    signal tapped(var event)
    signal turned(real steps)
    implicitWidth: 30; implicitHeight: 30
    radius: height / 2
    color: on ? Theme.ink : area.containsMouse ? Theme.hover : "transparent"
    scale: area.pressed ? .88 : 1
    Behavior on color { ColorAnimation { duration: 120 } }
    Behavior on scale { SpringAnimation { spring: 6; damping: .3 } }
    Sym { id: icon; anchors.centerIn: parent; color: root.on ? "#0a0c12" : root.tint }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: event => root.tapped(event)
        onWheel: wheel => root.turned(wheel.angleDelta.y / 120)
    }
}
