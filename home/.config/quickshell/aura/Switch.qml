import QtQuick

Rectangle {
    id: root
    property string sym
    property string label
    property string detail
    property bool on: false
    signal tapped()
    signal more()
    implicitHeight: 56
    radius: Theme.tile
    color: on ? Theme.active : area.containsMouse ? Theme.hover : Theme.faint
    scale: area.pressed ? .96 : 1
    Behavior on color { ColorAnimation { duration: 160 } }
    Behavior on scale { SpringAnimation { spring: 6; damping: .3 } }
    Sym { id: s; x: 12; width: 20; height: parent.height; name: root.sym; size: 20; color: root.on ? Theme.ink : Theme.muted }
    Column {
        anchors { left: s.right; leftMargin: 12; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        Label { width: parent.width; height: 20; text: root.label; font.weight: 600 }
        Label { width: parent.width; height: 16; text: root.detail; font.pixelSize: Theme.caption; color: root.on ? Qt.alpha(Theme.ink, .78) : Theme.muted }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.more() : root.tapped() }
}
