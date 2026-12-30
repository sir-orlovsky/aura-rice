import QtQuick

Rectangle {
    id: root
    property string sym
    property real value: 0
    signal moved(real to)
    signal pressedIcon()
    implicitHeight: 40
    radius: Theme.tile
    color: Theme.faint
    Rectangle {
        height: parent.height; radius: parent.radius
        width: Math.max(root.height, root.width * root.value)
        gradient: AuraGradient {}
        Behavior on width { enabled: !area.pressed; SpringAnimation { spring: 5; damping: .45 } }
    }
    Sym { width: root.height; height: parent.height; name: root.sym; size: 20; color: "#0a0c12" }
    MouseArea {
        id: area
        anchors.fill: parent
        function send(mouse) { root.moved(Math.max(0, Math.min(1, mouse.x / width))) }
        onPressed: mouse => mouse.x < root.height ? root.pressedIcon() : send(mouse)
        onPositionChanged: mouse => send(mouse)
        onWheel: wheel => root.moved(root.value + wheel.angleDelta.y / 120 * .05)
    }
}
