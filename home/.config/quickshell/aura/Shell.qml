pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower

// What is open, and the way windows are reached. Shortcuts arrive as Hyprland events, so no extra program is started.
Singleton {
    id: root
    property string mode: ""           // "", "hub" or "launcher"
    property string screen: ""
    property bool peek: false          // opened by pointing at the clock: closes when the pointer leaves, the keyboard stays with the window in use
    property string typed: ""          // typed while the hub was open; the app search starts with it
    // The monitor in use. Right after a cable was plugged in, Quickshell may not know it yet, so the name from Hyprland's own message counts.
    property string told: ""
    readonly property string here: {
        const real = n => !!n && Quickshell.screens.some(s => s.name === n), known = Hyprland.focusedMonitor?.name ?? ""
        return real(told) ? told : real(known) ? known : Quickshell.screens[0]?.name ?? ""
    }
    readonly property var hereScreen: Quickshell.screens.find(s => s.name === here) ?? Quickshell.screens[0]
    Connections { target: Quickshell; function onScreensChanged() { if (root.mode !== "" && !Quickshell.screens.some(s => s.name === root.screen)) root.close() } }

    signal minimized(var window)      // { address, x, y, w, h }
    signal overview()

    // Which screens show a fullscreen app (a maximized one does not count). Asked from Hyprland itself: what Quickshell remembers about
    // the windows was out of date once, and the panel opened behind the app.
    property var full: ({})      // name of the screen: true
    function fullscreenOn(name) { return full[name] === true }
    function look() { if (looking.running) looking.again = true; else looking.running = true }
    Process {
        id: looking
        property bool again: false
        command: ["sh", "-c", "echo [; timeout 2 hyprctl -j monitors; echo ,; timeout 2 hyprctl -j clients | grep -vE '^ *\"(title|initialTitle)\":'; echo ]"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const [monitors, clients] = JSON.parse(text), now = {}
                    for (const m of monitors) if (clients.some(c => c.fullscreen >= 2 && c.workspace?.id === m.activeWorkspace?.id)) now[m.name] = true
                    root.full = now
                } catch (e) { console.warn("fullscreen:", e) }
            }
        }
        onExited: if (again) { again = false; Qt.callLater(root.look) }
    }
    Timer { id: ask; interval: 120; running: true; onTriggered: { root.look(); Hyprland.refreshToplevels() } }      // shortly after something changed
    function toggle(what) {
        if (what !== "hub" && what !== "launcher") return
        if (mode === what && screen === here && !peek) { mode = ""; return }
        peek = false; screen = here; mode = what
    }
    function point(name) { if (mode !== "") return; peek = true; screen = name; mode = "hub" }
    function close() { mode = "" }
    onModeChanged: { look(); if (mode === "") peek = false; lua(`aura_open = ${mode ? `"${screen}"` : "nil"}`) }      // window_mode.lua: where clicks land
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
    function icon(cls) { return picture(entry(cls)?.icon || cls, "application-x-executable") }

    // Qt reads the list of icons once, when the bar starts. Icons of apps installed after that are looked up in their folders.
    property var found: ({})                    // name: path, or "" if there is none. Emptied after every install (Sys)
    readonly property var wanted: []
    function picture(name, otherwise) {
        const known = name ? Quickshell.iconPath(name, true) : ""
        if (known) return known
        if (name && !(name in found) && !wanted.includes(name)) { wanted.push(name); Qt.callLater(root.seek) }
        return (name && found[name]) || Quickshell.iconPath(otherwise)
    }
    function seek() {
        if (finder.running || !wanted.length) return
        finder.names = wanted.splice(0)
        finder.running = true
    }
    Process {
        id: finder
        property var names: []
        command: ["sh", "-c", `for n; do
            p=$(find -L ~/.local/share/icons/hicolor /usr/share/icons/hicolor \\( -name "$n.svg" -o -name "$n.png" \\) -printf '%P\\t%p\\n' 2>/dev/null | sort -V | tail -n 1 | cut -f 2)
            [ -n "$p" ] || p=$(find -L /usr/share/pixmaps -maxdepth 1 \\( -name "$n.svg" -o -name "$n.png" \\) 2>/dev/null | head -n 1)
            printf '%s\\n' "$p"
        done`, "sh", ...names]
        stdout: StdioCollector {
            onStreamFinished: {
                const paths = text.split("\n"), now = Object.assign({}, root.found)
                finder.names.forEach((n, i) => now[n] = paths[i] ? "file://" + paths[i] : "")
                root.found = now
            }
        }
        onExited: Qt.callLater(root.seek)
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "focusedmon") root.told = event.data.split(",")[0]
            if (/^(fullscreen|workspace)>?/.test(event.name)) root.look()       // at once, so the bar does not stay over the app
            if (/^(openwindow|closewindow|movewindow|changefloatingmode|fullscreen|workspace|focusedmon|monitoradded|monitorremoved)/.test(event.name)) ask.restart()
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
