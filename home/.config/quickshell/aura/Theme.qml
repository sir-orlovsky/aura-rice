pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// One look for everything: dark glass, white type, and two "aura" colours taken from the wallpaper.
Singleton {
    id: root
    property color a1: "#8f7bff"
    property color a2: "#3fd0ff"
    Behavior on a1 { ColorAnimation { duration: 900 } }
    Behavior on a2 { ColorAnimation { duration: 900 } }

    readonly property color glass: Qt.rgba(0.035, 0.04, 0.055, 0.72)
    readonly property color ink: "#f4f6fb"
    readonly property color muted: Qt.rgba(0.93, 0.95, 1, 0.60)
    readonly property color faint: Qt.rgba(0.93, 0.95, 1, 0.09)
    readonly property color hover: Qt.rgba(0.93, 0.95, 1, 0.14)
    readonly property color line: Qt.rgba(0.93, 0.95, 1, 0.13)
    readonly property color good: "#4be3a0"
    readonly property color warn: "#ffb454"
    readonly property color bad: "#ff6b7a"
    readonly property color news: "#4d9dff"
    readonly property string font: "Oxanium"
    readonly property string text: "Adwaita Sans"

    readonly property string wallpaper: Quickshell.env("HOME") + "/.config/hypr/wallpaper_effects/.wallpaper_current"
    FileView { path: root.wallpaper; preload: false; watchChanges: true; onFileChanged: again.restart() }
    Timer { id: again; interval: 400; onTriggered: { colours.source = ""; colours.source = "file://" + root.wallpaper } }
    ColorQuantizer {
        id: colours
        source: "file://" + root.wallpaper
        depth: 4
        rescaleSize: 64
        onColorsChanged: if (colors.length) root.pick(colors)
    }

    // The pair of tones that is colourful and clearly different; the cooler end comes second. Grey wallpapers keep violet and cyan.
    function pick(colors) {
        const all = colors.filter(c => c.hslHue >= 0 && c.hslSaturation > 0.16 && c.hslLightness > 0.05 && c.hslLightness < 0.95)
        const lift = h => Qt.hsla((h + 1) % 1, 0.95, 0.71, 1)
        const gap = (x, y) => { const d = Math.abs(x.hslHue - y.hslHue); return Math.min(d, 1 - d) }
        if (!all.length) { a1 = "#8f7bff"; a2 = "#3fd0ff"; return }
        let best = [all[0], all[0]], score = 0
        for (const x of all) for (const y of all) { const v = Math.min(gap(x, y), .28) * (x.hslSaturation + y.hslSaturation); if (v > score) { score = v; best = [x, y] } }
        const one = best[0].hslHue, two = gap(...best) > .07 ? best[1].hslHue : one - .15
        a1 = lift(Math.max(one, two)); a2 = lift(Math.min(one, two))
        borders.restart()
    }
    // Hyprland's active window edge and the lock screen use the same two colours.
    FileView { id: shared; path: Quickshell.statePath("colours.conf"); preload: false; printErrors: false }
    Timer { id: borders; interval: 1000; onTriggered: {
        const hex = c => c.toString().slice(1, 7)
        shared.setText(`$aura1 = rgb(${hex(root.a1)})\n$aura2 = rgb(${hex(root.a2)})\n`)
        Quickshell.execDetached(["hyprctl", "eval", `if aura_border then aura_border("${hex(root.a1)}", "${hex(root.a2)}") end`])
    } }
}
