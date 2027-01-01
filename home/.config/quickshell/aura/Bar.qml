import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property string mode: Shell.screen === modelData.name ? Shell.mode : ""
    readonly property bool held: mode !== "" && !Shell.peek      // everything else waits until it is closed

    anchors { top: true; left: true; right: true }
    exclusiveZone: Theme.gap + Theme.bar
    // Always the same height, enough for the open panels and their glow: changing it made the whole bar blink for one picture.
    implicitHeight: Theme.deck
    color: "transparent"
    WlrLayershell.namespace: "aura"
    WlrLayershell.layer: over ? WlrLayer.Overlay : WlrLayer.Top
    // A fullscreen app covers the bar, a maximized one does not. A panel opened there comes up over the app. Hyprland would leave the bar in
    // sight afterwards, so it hides itself until the app is no longer fullscreen.
    readonly property bool covered: Shell.fullscreenOn(monitor)
    property bool over: false
    readonly property bool shy: over && !held
    onHeldChanged: if (held && covered) over = true
    onCoveredChanged: if (!covered) over = false
    WlrLayershell.keyboardFocus: held ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: shy ? none : held ? null : pills
    Region { id: none }
    Region { id: pills; regions: [ Region { item: left }, Region { item: island }, Region { item: right },
        Region { x: island.x; y: 0; width: island.width; height: Theme.gap } ] }      // up to the edge of the screen
    BackgroundEffect.blurRegion: shy ? none : glassy
    Region { id: glassy; regions: [
        Region { item: left; radius: Theme.bar / 2 }, Region { item: island; radius: island.radius }, Region { item: right; radius: Theme.bar / 2 } ] }

    IdleInhibitor { window: win; enabled: Sys.awake }
    MouseArea { anchors.fill: parent; enabled: win.held; onPressed: Shell.close() }    // a click anywhere else closes the island

    // OLED screens burn in where the same thing glows for months. So the bar walks in a small circle, one real pixel every three minutes.
    Item {
        id: walk
        readonly property var path: [[0, 0], [1, 0], [2, 1], [2, 2], [2, 3], [1, 4], [0, 4], [-1, 4], [-2, 3], [-2, 2], [-2, 1], [-1, 0]]
        property int step: 0
        readonly property real dx: path[step][0] / Screen.devicePixelRatio
        readonly property real dy: path[step][1] / Screen.devicePixelRatio
        Timer { interval: 180000; running: true; repeat: true; onTriggered: if (win.mode === "") walk.step = (walk.step + 1) % walk.path.length }
    }
    Item {
        anchors.fill: parent
        opacity: win.shy ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 180 } }
        LeftPill { id: left; monitor: win.monitor; x: Theme.gap + walk.dx; y: Theme.gap + walk.dy }
        Island {
            id: island
            screenName: win.modelData.name
            mode: win.mode
            y: Theme.gap + walk.dy
            x: Math.round((win.width - width) / 2 * Screen.devicePixelRatio) / Screen.devicePixelRatio + walk.dx
        }
        RightPill { id: right; y: Theme.gap + walk.dy; x: win.width - width - Theme.gap + walk.dx }
    }
}
