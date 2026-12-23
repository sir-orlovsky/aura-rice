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

    anchors { top: true; left: true; right: true }
    exclusiveZone: 46
    // Tall only while the island is open, so the compositor has next to nothing to blend otherwise.
    implicitHeight: mode !== "" || island.height > 90 ? modelData.height : 150
    color: "transparent"
    WlrLayershell.namespace: "aura"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: mode !== "" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: mode !== "" ? null : pills
    Region { id: pills; regions: [ Region { item: left }, Region { item: island }, Region { item: right } ] }
    BackgroundEffect.blurRegion: Region { regions: [
        Region { item: left; radius: 19 }, Region { item: island; radius: island.radius }, Region { item: right; radius: 19 } ] }

    IdleInhibitor { window: win; enabled: Sys.awake }
    MouseArea { anchors.fill: parent; enabled: win.mode !== ""; onPressed: Shell.close() }    // a click anywhere else closes the island

    LeftPill { id: left; monitor: win.monitor; x: 10; y: 8 }
    Island {
        id: island
        screenName: win.modelData.name
        mode: win.mode
        y: 8
        x: Math.round((win.width - width) / 2)
    }
    RightPill { id: right; y: 8; x: win.width - width - 10 }
}
