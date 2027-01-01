pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.UPower

// What is open, and the way windows are reached. Shortcuts arrive as Hyprland events, so no extra program is started.
Singleton {
    id: root
    property string mode: ""           // "", "hub" or "launcher"
    property string screen: ""
    property bool peek: false          // opened by pointing at the clock: closes when the pointer leaves, the keyboard stays with the window in use
    property string typed: ""          // typed while the hub was open; the app search starts with it
    signal minimized(var window)      // { address, x, y, w, h }
    signal overview()

    function toggle(what) {
        const here = Hyprland.focusedMonitor?.name ?? ""
        if (mode === what && screen === here && !peek) { mode = ""; return }
        peek = false; screen = here; mode = what
    }
    function point(name) { if (mode !== "") return; peek = true; screen = name; mode = "hub" }
    function close() { mode = "" }
    onModeChanged: if (mode === "") peek = false
    function lua(code) { Quickshell.execDetached(["hyprctl", "eval", code]) }
    // Full power for a few seconds while an app starts: on battery that halves the wait. Battery saver is left alone.
    readonly property bool strong: PowerProfiles.hasPerformanceProfile     // also connects early, so the first start counts
    function boost() {
        if (!strong || PowerProfiles.profile === PowerProfile.PowerSaver) return
        PowerProfiles.profile = PowerProfile.Performance
        calm.restart()
    }
    // Also runs once when this shell starts, in case the last one ended in the middle of a boost.
    Timer { id: calm; interval: 4000; running: true; onTriggered: if (PowerProfiles.profile === PowerProfile.Performance) PowerProfiles.profile = PowerProfile.Balanced }

    // Apps get a place of their own, so nothing that happens to this shell can reach them.
    function start(command, folder) {
        boost()
        Quickshell.execDetached({ command: ["systemd-run", "--user", "--scope", "--quiet", "--collect", "--slice=app.slice", "--", ...command], workingDirectory: folder || Quickshell.env("HOME") })
    }
    function desktop(n) { Hyprland.dispatch(`hl.dsp.focus({ workspace = ${n} })`) }

    // An app's own icon and name, found by window class the way a taskbar does it.
    function entry(cls) {
        if (!cls) return null
        const low = cls.toLowerCase()
        return DesktopEntries.applications.values.find(e => e.startupClass.toLowerCase() === low || e.id.toLowerCase() === low)
            ?? DesktopEntries.heuristicLookup(cls)
    }
    function icon(cls) { return Quickshell.iconPath(entry(cls)?.icon || cls || "application-x-executable", "application-x-executable") }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom") return
            const [word, what, address, x, y, w, h] = event.data.split(" ")
            if (word !== "aura") return
            if (what === "minimized") root.minimized({ address: address.replace("0x", ""), x: +x, y: +y, w: +w, h: +h })
            else if (what === "boost") root.boost()
            else if (what === "windows") root.overview()
            else root.toggle(what)
        }
    }
}
