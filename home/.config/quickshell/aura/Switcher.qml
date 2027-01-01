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
    BackgroundEffect.blurRegion: Region { item: box; radius: box.radius }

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

    // Every card is as wide as its window needs: name and cross in one line, the whole picture below, nothing around it.
    // Rows are centred; many windows make the pictures smaller until all fit.
    property var shapes: ({})        // address: width / height
    function shape(t) {
        const size = t?.lastIpcObject?.size
        return shapes[t?.address] ?? (size?.[1] > 0 ? size[0] / size[1] : 1.6)
    }
    readonly property var plan: {
        const inside = 8, room = width - 128      // a card: 8, line of 24, 8, picture, 8
        for (const tall of [144, 120, 96, 72]) {
            const rows = []; let row = null
            list.forEach((t, i) => {
                const w = Math.round(Math.max(Math.min(tall, 128), Math.min(tall * 1.8, tall * shape(t))) / 4) * 4 + 2 * inside
                if (!row || row.w + Theme.gap + w > room) rows.push(row = { w: -Theme.gap, cards: [] })
                row.cards.push({ i, x: row.w + Theme.gap, w }); row.w += Theme.gap + w
            })
            const step = tall + 48, wide = Math.max(0, ...rows.map(r => r.w)), high = rows.length * (step + Theme.gap) - Theme.gap
            if (high > height - 160 && tall > 72) continue
            const at = []
            rows.forEach((r, n) => r.cards.forEach(c => at[c.i] = { x: Math.round((wide - r.w) / 8) * 4 + c.x, y: n * (step + Theme.gap), w: c.w, h: step, row: n }))
            return { at, wide, high, tall }
        }
        return { at: [], wide: 0, high: 0, tall: 0 }
    }
    function above(by) {        // the card in the next row that is closest
        const me = plan.at[chosen], row = plan.at.map((c, i) => ({ c, i })).filter(e => e.c.row === me?.row + by)
        const far = e => Math.abs(e.c.x + e.c.w / 2 - me.x - me.w / 2)
        if (row.length) chosen = row.reduce((a, b) => far(b) < far(a) ? b : a).i
    }

    Item {
        id: box
        readonly property int pad: 12
        readonly property int radius: Theme.tile + pad
        x: Math.round((win.width - width) / 8) * 4; y: Math.round((win.height - height) / 8) * 4
        width: win.plan.wide + 2 * pad; height: win.plan.high + 2 * pad
        opacity: win.shown ? 1 : 0
        scale: win.shown ? 1 : .94
        Behavior on opacity { NumberAnimation { id: fade; duration: 110 } }
        Behavior on scale { SpringAnimation { spring: 5; damping: .4 } }
        focus: true
        Keys.onPressed: event => {
            const step = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Tab]: 1 }[event.key]
            if (event.key === Qt.Key_Escape) win.shown = false
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) win.go(win.chosen)
            else if (event.key === Qt.Key_Up) win.above(-1)
            else if (event.key === Qt.Key_Down) win.above(1)
            else if (step) win.chosen = Math.max(0, Math.min(win.list.length - 1, win.chosen + step))
        }
        Glass { anchors.fill: parent; radius: box.radius; glow: .34 }

        Rectangle {     // glides from window to window
            readonly property var at: win.plan.at[win.chosen] ?? null
            visible: at !== null
            x: box.pad + (at?.x ?? 0); y: box.pad + (at?.y ?? 0); width: at?.w ?? 0; height: at?.h ?? 0; radius: Theme.tile
            color: Theme.hover; border { width: Theme.px(2, Screen.devicePixelRatio); color: Theme.a1 }
            Behavior on x { SpringAnimation { spring: 6; damping: .42 } }
            Behavior on y { SpringAnimation { spring: 6; damping: .42 } }
            Behavior on width { SpringAnimation { spring: 6; damping: .42 } }
        }
        Repeater {
            model: ScriptModel { values: win.list }
            delegate: Item {
                id: card
                required property var modelData
                required property int index
                readonly property var at: win.plan.at[index] ?? ({ x: 0, y: 0, w: 0, h: 0 })
                readonly property string cls: modelData?.wayland?.appId ?? ""
                readonly property bool away: /^special:/.test(modelData?.workspace?.name ?? "")
                readonly property bool near: index === win.chosen || over.containsMouse || cross.containsMouse
                x: box.pad + at.x; y: box.pad + at.y; width: at.w; height: at.h
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onEntered: if (win.stay) win.chosen = card.index; onClicked: win.go(card.index) }
                IconImage { id: ico; x: 8; y: 12; implicitSize: 16; source: Shell.icon(card.cls) }
                Label { anchors { left: ico.right; leftMargin: 8; right: parent.right; rightMargin: card.near ? 36 : 12 } y: 8; height: 24; text: card.modelData?.title || card.cls; font.pixelSize: Theme.caption; color: card.near ? Theme.ink : Theme.muted }
                Rectangle {     // closes the window; the cards stay
                    id: shut
                    anchors { right: parent.right; rightMargin: 8 }
                    y: 8; width: 24; height: 24; radius: Theme.small
                    color: cross.pressed ? "#c93545" : cross.containsMouse ? "#e5484d" : Qt.alpha("#e5484d", 0)
                    opacity: card.near ? 1 : 0
                    Behavior on color { ColorAnimation { duration: 90 } }
                    Behavior on opacity { NumberAnimation { duration: 90 } }
                    Cross { color: cross.containsMouse ? "#ffffff" : Theme.ink }
                    MouseArea { id: cross; anchors.fill: parent; enabled: card.near; hoverEnabled: true; onClicked: Shell.lua(`desktop.close("0x${card.modelData.address}")`) }
                }
                ClippingRectangle {
                    x: 8; y: 40; width: parent.width - 16; height: win.plan.tall; radius: Theme.small; color: Theme.faint
                    opacity: card.away ? .55 : 1
                    IconImage { anchors.centerIn: parent; implicitSize: 40; source: Shell.icon(card.cls); visible: !view.hasContent }
                    ScreencopyView {
                        id: view
                        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
                        readonly property real shape: win.shape(card.modelData)
                        captureSource: win.visible ? card.modelData?.wayland ?? null : null; live: false
                        constraintSize: Qt.size(Math.max(parent.width, parent.height * shape), Math.max(parent.height, parent.width / shape))     // fills the card
                        onSourceSizeChanged: if (sourceSize.height > 0 && card.modelData) { const s = Object.assign({}, win.shapes); s[card.modelData.address] = sourceSize.width / sourceSize.height; win.shapes = s }
                    }
                }
            }
        }
    }
}
