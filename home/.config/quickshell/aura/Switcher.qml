import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland

// Alt+Tab. Hyprland (window_mode.lua) keeps the list and the choice; this only draws them:
//   switcher show N address,address,...    switcher select N    switcher hide
PanelWindow {
    id: win
    property var list: []
    property int chosen: 0
    property bool shown: false
    property bool stay: false          // Super+A: all windows, stays open until something is chosen
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: shown || fade.running
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "aura-switcher"
    WlrLayershell.layer: WlrLayer.Overlay
    mask: stay ? null : only
    Region { id: only; item: box }
    WlrLayershell.keyboardFocus: shown && stay ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    MouseArea { anchors.fill: parent; enabled: win.stay; onPressed: win.shown = false }
    function go(i) {
        const t = list[i]; shown = false
        if (t) Shell.lua(stay ? `desktop.pick("0x${t.address}")` : `desktop.choose(${i + 1})`)
    }
    Connections {
        target: Shell
        function onOverview() {
            if (win.shown) { win.shown = false; return }
            win.list = Hyprland.toplevels.values.filter(t => t.workspace && !/scratch|dropterm/.test(t.workspace.name)).sort((a, b) => (a.workspace.id > 0 ? a.workspace.id : 99) - (b.workspace.id > 0 ? b.workspace.id : 99))
            win.chosen = Math.max(0, win.list.findIndex(t => t.activated))
            win.stay = true; win.shown = win.list.length > 0
        }
    }
    BackgroundEffect.blurRegion: Region { item: box; radius: 28 }

    Connections {       // all windows: a closed one leaves the cards (in Alt+Tab window_mode.lua sends the new list)
        target: Hyprland.toplevels
        enabled: win.stay && win.shown
        function onValuesChanged() {
            const now = Hyprland.toplevels.values, left = win.list.filter(t => t && now.includes(t))
            if (left.length === win.list.length) return
            const before = win.list.slice(0, win.chosen).filter(t => !t || !now.includes(t)).length
            win.chosen = Math.max(0, Math.min(win.chosen - before, left.length - 1))
            win.list = left
            if (!left.length) win.shown = false
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom" || !event.data.startsWith("switcher ")) return
            const [, what, n, addresses] = event.data.split(" ")
            if (what === "show") {
                win.list = addresses.split(",").map(a => Hyprland.toplevels.values.find(t => t.address === a.replace("0x", ""))).filter(t => t)
                win.chosen = n - 1
                win.stay = false
                win.shown = true
            } else if (what === "select") win.chosen = n - 1
            else if (!win.stay) win.shown = false
        }
    }

    Item {
        id: box
        readonly property int columns: Math.min(win.list.length, Math.floor((win.width - 120) / 216))
        anchors.centerIn: parent
        width: grid.width + 28; height: grid.height + 28
        opacity: win.shown ? 1 : 0
        scale: win.shown ? 1 : .94
        Behavior on opacity { NumberAnimation { id: fade; duration: 110 } }
        Behavior on scale { SpringAnimation { spring: 5; damping: .4 } }
        focus: true
        Keys.onPressed: event => {
            const step = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Tab]: 1, [Qt.Key_Up]: -columns, [Qt.Key_Down]: columns }[event.key]
            if (event.key === Qt.Key_Escape) win.shown = false
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) win.go(win.chosen)
            else if (step) win.chosen = Math.max(0, Math.min(win.list.length - 1, win.chosen + step))
        }
        Glass { anchors.fill: parent; radius: 28; glow: .3 }

        Rectangle {     // glides from window to window
            readonly property Item at: cards.count > win.chosen && win.chosen >= 0 ? cards.itemAt(win.chosen) : null
            visible: at !== null
            x: grid.x + (at?.x ?? 0); y: grid.y + (at?.y ?? 0); width: 208; height: 158; radius: 18
            color: Theme.hover; border.width: 2; border.color: Theme.a2
            Behavior on x { SpringAnimation { spring: 6; damping: .42 } }
            Behavior on y { SpringAnimation { spring: 6; damping: .42 } }
        }
        Grid {
            id: grid
            x: 14; y: 14
            columns: box.columns; spacing: 8
            Repeater {
                id: cards
                model: ScriptModel { values: win.list }
                delegate: Item {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property string cls: modelData.wayland?.appId ?? ""
                    readonly property bool away: /^special:/.test(modelData.workspace?.name ?? "")
                    width: 208; height: 158
                    ClippingRectangle {
                        id: frame
                        x: 10; y: 10; width: 188; height: 112; radius: 11; color: Qt.alpha("#000000", .35)
                        opacity: card.away ? .6 : 1
                        IconImage { anchors.centerIn: parent; implicitSize: 48; source: Shell.icon(card.cls); visible: !view.hasContent }
                        ScreencopyView { id: view; anchors.centerIn: parent; captureSource: win.visible ? card.modelData.wayland : null; live: false; constraintSize: Qt.size(188, 112) }
                    }
                    IconImage { id: ico; x: 12; anchors { top: frame.bottom; topMargin: 8 } implicitSize: 18; source: Shell.icon(card.cls) }
                    Label { anchors { left: ico.right; leftMargin: 8; right: parent.right; rightMargin: 12; verticalCenter: ico.verticalCenter } text: card.modelData.title || card.cls; font.pixelSize: 12; color: card.index === win.chosen ? Theme.ink : Theme.muted }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onEntered: if (win.stay) win.chosen = card.index; onClicked: win.go(card.index) }
                    Rectangle {     // closes the window; the cards stay
                        anchors { top: frame.top; right: frame.right; margins: 6 }
                        width: 26; height: 26; radius: 13
                        color: cross.containsMouse ? Theme.bad : Qt.alpha("#0a0c12", .8)
                        opacity: card.index === win.chosen || over.containsMouse || cross.containsMouse ? 1 : 0
                        visible: opacity > 0
                        scale: cross.pressed ? .88 : 1
                        Behavior on opacity { NumberAnimation { duration: 90 } }
                        Behavior on color { ColorAnimation { duration: 90 } }
                        Sym { anchors.centerIn: parent; name: "dismiss"; size: 14; color: cross.containsMouse ? "#0a0c12" : Theme.ink }
                        MouseArea { id: cross; anchors.fill: parent; hoverEnabled: true; onClicked: Shell.lua(`desktop.close("0x${card.modelData.address}")`) }
                    }
                }
            }
        }
    }
}
