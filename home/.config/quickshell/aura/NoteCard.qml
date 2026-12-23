import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

Rectangle {
    id: root
    property var note: null
    property bool plain: false
    signal done()
    implicitHeight: 62
    radius: 20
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
        anchors { left: parent.left; leftMargin: 11; verticalCenter: parent.verticalCenter }
        width: 40; height: 40; radius: 13; color: Theme.faint
        IconImage {
            anchors.centerIn: parent
            implicitSize: root.note?.image ? 40 : 26
            source: root.note?.image || Quickshell.iconPath(root.note?.appIcon || root.note?.desktopEntry || (root.note?.appName ?? "").toLowerCase(), "dialog-information")
        }
    }
    Column {
        anchors { left: picture.right; leftMargin: 12; right: shut.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
        spacing: 3
        Label { width: parent.width; text: root.note?.summary ?? ""; font.weight: 600; font.pixelSize: 14 }
        Text { width: parent.width; visible: text !== ""; text: (root.note?.body ?? "").replace(/\n+/g, "  "); textFormat: Text.StyledText; color: Theme.muted; font.family: Theme.text; font.pixelSize: 12; elide: Text.ElideRight; maximumLineCount: 1; wrapMode: Text.Wrap }
    }
    Tap { id: shut; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } sym: "dismiss_16"; size: 14; opacity: area.containsMouse || root.plain ? .8 : 0; onTapped: { root.note?.dismiss(); root.done() } }
}
