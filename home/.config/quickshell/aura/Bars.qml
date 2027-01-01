import QtQuick

// The music itself, as eight small bars.
Row {
    property real size: 16
    spacing: 2
    Repeater {
        model: parent.visible ? 8 : 0
        Rectangle {
            required property int index
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(2, parent.size / 7); radius: 2
            height: Math.max(width, parent.size * Sys.bars[index])
            color: Qt.tint(Theme.a1, Qt.alpha(Theme.a2, index / 7))
            Behavior on height { NumberAnimation { duration: 60 } }
        }
    }
}
