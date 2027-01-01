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
    // Tall only while the island is open, so the compositor has next to nothing to blend otherwise.
    implicitHeight: mode !== "" || island.height > 90 ? modelData.height : 150
    color: "transparent"
    WlrLayershell.namespace: "aura"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: held ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: held ? null : pills
    Region { id: pills; regions: [ Region { item: left }, Region { item: island }, Region { item: right },
        Region { x: island.x; y: 0; width: island.width; height: Theme.gap } ] }      // up to the edge of the screen
    BackgroundEffect.blurRegion: Region { regions: [
        Region { item: left; radius: Theme.bar / 2 }, Region { item: island; radius: island.radius }, Region { item: right; radius: Theme.bar / 2 } ] }

    IdleInhibitor { window: win; enabled: Sys.awake }
    MouseArea { anchors.fill: parent; enabled: win.held; onPressed: Shell.close() }    // a click anywhere else closes the island

    LeftPill { id: left; monitor: win.monitor; x: Theme.gap; y: Theme.gap }
    Island {
        id: island
        screenName: win.modelData.name
        mode: win.mode
        y: Theme.gap
        x: Math.round((win.width - width) / 2 * Screen.devicePixelRatio) / Screen.devicePixelRatio
    }
    RightPill { id: right; y: Theme.gap; x: win.width - width - Theme.gap }
}
