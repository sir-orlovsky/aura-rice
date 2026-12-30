import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

Rectangle {
    id: root
    property var note: null
    property bool plain: false
    signal done()
    implicitHeight: 64
    radius: Theme.tile
    color: plain ? "transparent" : area.containsMouse ? Theme.hover : Theme.faint
    Behavior on color { ColorAnimation { duration: 120 } }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            const n = root.note
            const open = n?.actions.find(a => a.identifier === "default") ?? null
            if (open) open.invoke()
            else if (n) n.dismiss()
            root.done()
        }
    }
    ClippingRectangle {
        id: picture
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        width: 40; height: 40; radius: Theme.small; color: Theme.faint
        IconImage {
            anchors.centerIn: parent
            implicitSize: root.note?.image ? 40 : 24
            source: root.note?.image || Quickshell.iconPath(root.note?.appIcon || root.note?.desktopEntry || (root.note?.appName ?? "").toLowerCase(), "dialog-information")
        }
    }
    Column {
        anchors { left: picture.right; leftMargin: 12; right: shut.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        Label { width: parent.width; height: 20; text: root.note?.summary ?? ""; font.weight: 600 }
        Label { width: parent.width; height: 16; visible: text !== ""; text: (root.note?.body ?? "").replace(/\n+/g, "  "); textFormat: Text.StyledText; color: Theme.muted; font.pixelSize: Theme.caption; maximumLineCount: 1; wrapMode: Text.Wrap }
    }
    Tap { id: shut; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } opacity: area.containsMouse || root.plain ? .8 : 0; onTapped: { root.note?.dismiss(); root.done() }
        Cross {} }
}
