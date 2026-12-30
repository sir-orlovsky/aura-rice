import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets

// The state of the laptop. Every symbol does the obvious thing; the bell opens the hub.
Item {
    id: root
    height: Theme.bar
    width: row.width + 8
    Behavior on width { SpringAnimation { spring: 4.2; damping: .4; epsilon: .3 } }
    Glass { anchors.fill: parent }
    Row {
        id: row
        x: 4; height: parent.height; spacing: 4
        Repeater {
            model: SystemTray.items
            delegate: Item {
                id: item
                required property var modelData
                visible: !/nm-applet|blueman/i.test(modelData.id)
                width: 28; height: row.height
                IconImage { anchors.centerIn: parent; implicitSize: 16; source: item.modelData.icon }
                QsMenuAnchor { id: menu; menu: item.modelData.menu; anchor.item: item; anchor.edges: Edges.Bottom; anchor.gravity: Edges.Bottom }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: event => event.button === Qt.RightButton || item.modelData.onlyMenu ? menu.open() : item.modelData.activate()
                }
            }
        }
        Item {
            width: 32; height: row.height
            Label { id: code; anchors.centerIn: parent; text: Sys.layoutCode; font.pixelSize: Theme.caption; font.weight: 600; color: Sys.layoutCode === "CH" ? Theme.muted : Theme.a1 }
            MouseArea { anchors.fill: parent; onClicked: Sys.nextLayout() }
        }
        Tap { anchors.verticalCenter: parent.verticalCenter; sym: Sys.networkIcon; onTapped: event => event.button === Qt.RightButton ? Shell.start(["nm-connection-editor"]) : Shell.toggle("hub") }
        Tap { anchors.verticalCenter: parent.verticalCenter; visible: Sys.blueCount > 0; sym: "bluetooth_connected"; onTapped: Shell.start(["blueman-manager"]) }
        Tap { anchors.verticalCenter: parent.verticalCenter; sym: Sys.volumeIcon; onTapped: event => event.button === Qt.RightButton ? Shell.start(["pavucontrol"]) : Sys.sink.muted = !Sys.muted; onTurned: steps => Sys.setVolume(Sys.volume + steps * .05) }
        Item {
            visible: Sys.hasBattery
            width: cell.width; height: row.height
            Rectangle {     // the battery is its own gauge
                id: cell
                anchors.centerIn: parent
                width: 40; height: 20; radius: 10
                color: Theme.faint
                readonly property color tone: Sys.plugged ? Theme.good : Sys.charge <= 15 ? Theme.bad : Sys.charge <= 30 ? Theme.warn : Theme.ink
                Rectangle {
                    height: parent.height; radius: 10
                    width: Math.max(20, parent.width * Sys.charge / 100)
                    color: Qt.alpha(cell.tone, .32)
                    Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                }
                Label { anchors.centerIn: parent; text: Sys.charge; font.pixelSize: Theme.caption; font.weight: 600; color: cell.tone }
            }
        }
        Tap {
            anchors.verticalCenter: parent.verticalCenter
            sym: Sys.quiet ? "alert_off" : "alert"
            onTapped: event => { if (event.button === Qt.RightButton) Sys.quiet = !Sys.quiet; else Shell.toggle("hub") }
            Rectangle { visible: Sys.notes.length > 0; x: 16; y: 4; width: 8; height: 8; radius: 4; color: Theme.a1 }
        }
    }
}
