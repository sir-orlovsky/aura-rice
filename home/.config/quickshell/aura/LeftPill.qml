import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets

// Launcher, the running apps (a number that opens into icons under the pointer) and the desktops.
Item {
    id: root
    required property var monitor
    height: 38
    width: row.width + 14
    Behavior on width { SpringAnimation { spring: 4.2; damping: .38; epsilon: .3 } }

    readonly property var windows: Hyprland.toplevels.values.filter(t => t.monitor === monitor && t.workspace
        && /^(\d+|special:minimized|special:underlay-\d+)$/.test(t.workspace.name))
    readonly property bool open: apps.hovered || shut.running
    function away(t) { return t.workspace?.name === "special:minimized" }

    Glass { id: glass; anchors.fill: parent; radius: 19 }

    Row {
        id: row
        x: 7; height: parent.height; spacing: 4

        Item {      // the Arch logo opens the app menu
            width: 30; height: parent.height
            Text {
                anchors.centerIn: parent
                text: ""
                font.family: "Symbols Nerd Font"; font.pixelSize: 21
                renderType: Text.CurveRendering
                color: markArea.containsMouse ? Theme.a2 : "#1793d1"
                Behavior on color { ColorAnimation { duration: 160 } }
                scale: markArea.pressed ? .8 : markArea.containsMouse ? 1.18 : 1
                Behavior on scale { SpringAnimation { spring: 5; damping: .25 } }
            }
            MouseArea { id: markArea; anchors.fill: parent; hoverEnabled: true; onClicked: Shell.toggle("launcher") }
        }

        Item {
            id: apps
            property bool hovered: hover.hovered
            visible: root.windows.length > 0
            height: parent.height
            width: root.open ? icons.width : count.width
            clip: true
            Behavior on width { SpringAnimation { spring: 4.2; damping: .38; epsilon: .3 } }
            HoverHandler { id: hover; onHoveredChanged: if (!hovered) shut.restart() }
            Timer { id: shut; interval: 260 }

            Rectangle {
                id: count
                anchors.verticalCenter: parent.verticalCenter
                height: 24; width: number.implicitWidth + 20; radius: 12
                color: Theme.faint
                opacity: root.open ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 120 } }
                Label { id: number; anchors.centerIn: parent; text: root.windows.length; font.weight: 600 }
                SequentialAnimation {       // a window just landed here
                    id: bump
                    NumberAnimation { target: count; property: "scale"; to: 1.35; duration: 90; easing.type: Easing.OutCubic }
                    SpringAnimation { target: count; property: "scale"; to: 1; spring: 5; damping: .18 }
                }
                Connections { target: Shell; function onMinimized() { bump.restart() } }
            }
            Row {
                id: icons
                height: parent.height
                opacity: root.open ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 160 } }
                Repeater {
                    model: ScriptModel { values: root.windows }
                    delegate: Item {
                        id: app
                        required property var modelData
                        required property int index
                        readonly property string cls: modelData.wayland?.appId ?? ""
                        width: 34; height: icons.height
                        scale: root.open ? 1 : .4
                        Behavior on scale { SequentialAnimation { PauseAnimation { duration: root.open ? Math.max(0, Math.min(app.index, 8)) * 22 : 0 } SpringAnimation { spring: 5; damping: .26 } } }
                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: 22
                            source: Shell.icon(app.cls)
                            opacity: root.away(app.modelData) ? .45 : 1
                            scale: appArea.pressed ? .85 : appArea.containsMouse ? 1.2 : 1
                            Behavior on scale { SpringAnimation { spring: 6; damping: .28 } }
                        }
                        Rectangle {
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 3 }
                            height: 2.5; radius: 2
                            width: app.modelData.activated ? 14 : 4
                            color: app.modelData.activated ? Theme.a2 : Theme.muted
                            visible: !root.away(app.modelData)
                            Behavior on width { SpringAnimation { spring: 5; damping: .3 } }
                        }
                        MouseArea {
                            id: appArea
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            onClicked: event => {
                                const address = `"0x${app.modelData.address}"`
                                if (event.button === Qt.MiddleButton) app.modelData.wayland?.close()
                                else Shell.lua(app.modelData.activated && !root.away(app.modelData) ? `desktop.minimize(${address})` : `desktop.focus(${address})`)
                            }
                        }
                    }
                }
            }
        }

        Item {
            id: desks
            readonly property int shown: root.monitor?.activeWorkspace?.id ?? 1
            readonly property var used: { const s = new Set(); for (const w of root.windows) { const n = +(w.workspace.name.match(/^(?:special:underlay-)?(\d+)$/)?.[1] ?? 0); if (n) s.add(n) } return s }
            readonly property var list: { const r = []; const fixed = Hyprland.monitors.values.length === 1 ? 3 : 0; for (let n = 1; n <= 10; n++) if (n === shown || used.has(n) || n <= fixed) r.push(n); return r }
            readonly property int at: Math.max(0, list.indexOf(shown))
            height: parent.height
            width: list.length * 26
            Rectangle {     // stretches towards the new desktop, then lets go of the old one
                property real from: desks.at * 26
                property real to: from + 26
                x: a; width: Math.max(22, b - a); y: 8; height: 22; radius: 11
                property real a: from + 1
                property real b: to - 1
                Behavior on a { NumberAnimation { duration: 340; easing.type: Easing.OutQuint } }
                Behavior on b { NumberAnimation { duration: 190; easing.type: Easing.OutQuint } }
                gradient: Gradient { orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Theme.a1 } GradientStop { position: 1; color: Theme.a2 } }
            }
            Repeater {
                model: ScriptModel { values: desks.list }
                delegate: Item {
                    id: desk
                    required property int modelData
                    required property int index
                    x: index * 26; width: 26; height: desks.height
                    Label {
                        anchors.centerIn: parent
                        text: desk.modelData
                        font.weight: desk.modelData === desks.shown ? 700 : 500
                        font.pixelSize: 13
                        color: desk.modelData === desks.shown ? "#0a0c12" : desks.used.has(desk.modelData) || deskArea.containsMouse ? Theme.ink : Qt.alpha(Theme.ink, .35)
                        Behavior on color { ColorAnimation { duration: 160 } }
                    }
                    MouseArea { id: deskArea; anchors.fill: parent; hoverEnabled: true; onClicked: Shell.desktop(desk.modelData) }
                }
            }
        }
    }
}
