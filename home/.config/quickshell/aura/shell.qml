//@ pragma UseQApplication
//@ pragma IconTheme Fluent-Explorer
//@ pragma StateDir $BASE/aura
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
import QtQuick
import Quickshell
import Quickshell.Wayland

// Aura: top bar, island, hub, app menu, notifications and Alt+Tab in one program.
ShellRoot {
    Variants { model: Quickshell.screens; Bar {} }
    // A click below the bar's window closes the panel too.
    Variants { model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            visible: Shell.mode !== "" && !Shell.peek && Shell.screen === modelData.name
            anchors { top: true; bottom: true; left: true; right: true }
            margins.top: Theme.deck
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "aura-catch"
            MouseArea { anchors.fill: parent; onPressed: Shell.close() }
        }
    }
    Switcher {}
    Flight {}
}
