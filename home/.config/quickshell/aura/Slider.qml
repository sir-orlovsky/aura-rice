import QtQuick

Rectangle {
    id: root
    property string sym
    property real value: 0
    signal moved(real to)
    signal pressedIcon()
    implicitHeight: 38
    radius: 19
    color: Theme.faint
    clip: true
    Rectangle {
        height: parent.height; radius: 19
        width: Math.max(38, root.width * root.value)
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(Theme.a1, .85) } GradientStop { position: 1; color: Qt.alpha(Theme.a2, .85) } }
        Behavior on width { enabled: !area.pressed; SpringAnimation { spring: 5; damping: .45 } }
    }
    Sym { x: 10; height: parent.height; name: root.sym; color: "#0a0c12" }
    MouseArea {
        id: area
        anchors.fill: parent
        function send(mouse) { root.moved(Math.max(0, Math.min(1, mouse.x / width))) }
        onPressed: mouse => mouse.x < 32 ? root.pressedIcon() : send(mouse)
        onPositionChanged: mouse => send(mouse)
        onWheel: wheel => root.moved(root.value + wheel.angleDelta.y / 120 * .05)
    }
}
