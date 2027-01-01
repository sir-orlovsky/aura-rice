import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland

// A minimized window is gone at once; its picture then flies into the counter in the top bar. Decoration only, never in the way.
PanelWindow {
    id: win
    property var from: ({ x: 0, y: 0, w: 1, h: 1 })
    property var source: null
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: fly.running
    mask: Region {}
    WlrLayershell.namespace: "aura-flight"
    WlrLayershell.layer: WlrLayer.Overlay

    Connections {
        target: Shell
        function onMinimized(w) {
            fly.stop()
            win.from = { x: w.x - win.screen.x, y: w.y - win.screen.y, w: w.w, h: w.h }
            win.source = Hyprland.toplevels.values.find(t => t.address === w.address) ?? null
            fly.start()
        }
    }
    ClippingRectangle {
        id: ghost
        property real t: 0                       // 0 where the window was, 1 in the counter
        readonly property real late: t * t       // the width follows later than the height: it narrows as it goes
        width: win.from.w + (44 - win.from.w) * t; height: win.from.h + (26 - win.from.h) * (1 - (1 - t) * (1 - t))
        x: win.from.x + (44 - win.from.x) * t; y: win.from.y + (14 - win.from.y) * late
        radius: 14 - 2 * t
        color: Theme.glass
        opacity: 1 - Math.max(0, t - .72) / .28
        border.width: Theme.px(2, Screen.devicePixelRatio); border.color: Qt.alpha(Theme.a1, .9 * Math.min(1, t * 4))
        ScreencopyView { anchors.fill: parent; captureSource: win.source?.wayland ?? null; live: false; opacity: 1 - ghost.t * .5 }
        IconImage { anchors.centerIn: parent; implicitSize: Math.min(44, ghost.height * .7); source: Shell.icon(win.source?.wayland?.appId ?? ""); opacity: Math.min(1, ghost.t * 2) }
    }
    NumberAnimation { id: fly; target: ghost; property: "t"; from: 0; to: 1; duration: 300; easing.type: Easing.InOutCubic; onFinished: win.source = null }
}
