import QtQuick

Rectangle {
    id: root
    property string sym
    property string label
    property string detail
    property bool on: false
    signal tapped()
    signal more()
    implicitHeight: 52
    radius: 18
    color: on ? Qt.alpha(Theme.a1, .26) : area.containsMouse ? Theme.hover : Theme.faint
    border.width: 1
    border.color: on ? Qt.alpha(Theme.a1, .6) : "transparent"
    scale: area.pressed ? .95 : 1
    Behavior on color { ColorAnimation { duration: 160 } }
    Behavior on scale { SpringAnimation { spring: 6; damping: .3 } }
    Sym { id: s; x: 14; height: parent.height; name: root.sym; size: 20; color: root.on ? Theme.ink : Theme.muted }
    Column {
        anchors { left: s.right; leftMargin: 11; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        Label { width: parent.width; text: root.label; font.pixelSize: 13; font.weight: 600 }
        Label { width: parent.width; visible: text !== ""; text: root.detail; font.pixelSize: 11; color: Theme.muted }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.more() : root.tapped() }
}
