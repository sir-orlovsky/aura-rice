//@ pragma UseQApplication
//@ pragma IconTheme Fluent-Explorer
//@ pragma StateDir $BASE/aura
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
import Quickshell

// Aura: top bar, island, hub, app menu, notifications and Alt+Tab in one program.
ShellRoot {
    Variants { model: Quickshell.screens; Bar {} }
    Switcher {}
    Flight {}
}
