//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam

// The lock screen. ~/.local/bin/aura-lock starts it, it ends when the screen is unlocked, so it needs no memory in between.
// The desktop burns away and leaves the lock screen; after the password the lock screen burns away and leaves the desktop.
ShellRoot {
    id: root
    settings.watchFiles: false
    readonly property string run: Quickshell.env("AURA_LOCK_DIR")      // private folder in memory: pictures of the screens, marks for aura-lock
    readonly property bool burn: Quickshell.env("AURA_LOCK_BURN") !== "0"      // while locking; off before sleep. Unlocking always burns.
    property bool ready: false
    property bool leaving: false

    // --- what every screen shows
    property string typed
    property bool caps: false
    // The key that wakes a dark screen is not part of the password. After a break, up to three characters are dropped if nothing follows them;
    // whoever types on, maybe before the picture is back, loses nothing. What is left standing in the field goes after a while.
    property real touched: 0            // the last key or move of the mouse
    property bool waking: false
    function touch(key) { const now = Date.now(); if (key && typed === "" && now - touched > 30000) waking = true; touched = now }
    onTypedChanged: if (typed === "") stale.stop(); else stale.restart()
    Timer { id: stale; interval: root.waking ? 1200 : 20000
        onTriggered: {
            if (root.checking || root.leaving) return
            const keep = root.waking && root.typed.length > 3
            root.waking = false
            if (keep) restart(); else root.typed = ""
        } }
    property bool checking: false
    property string note
    signal wrong()
    property color a1: "#8f7bff"
    property color a2: "#3fd0ff"
    property var weather: ["", "", ""]
    property var power: ["", ""]
    property string layout
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property date now: clock.date

    FileView { path: Quickshell.env("HOME") + "/.local/state/aura/colours.conf"; blockLoading: true
        onLoaded: { const m = text().match(/rgb\(([0-9a-f]{6})\)/g) || []; if (m.length > 1) { root.a1 = "#" + m[0].slice(4, 10); root.a2 = "#" + m[1].slice(4, 10) } } }
    Process { id: sky; command: [Quickshell.env("HOME") + "/.local/bin/lock-weather"]; running: true
        stdout: StdioCollector { onStreamFinished: { const l = text.split("\n"); root.weather = l.length > 2 ? l : ["", "", ""] } } }
    Process { id: battery; running: true
        command: ["sh", "-c", "uptime -p; for b in /sys/class/power_supply/BAT*; do echo \"$(cat $b/capacity)%$([ \"$(cat $b/status)\" = Charging ] && echo '  charging')\"; break; done"]
        stdout: StdioCollector { onStreamFinished: root.power = text.split("\n") } }
    Process { id: keys; command: ["sh", "-c", "hyprctl devices -j | jq -r 'first(.keyboards[] | select(.main)) | \"\\(.layout)|\\(.active_layout_index)\"'"]; running: true
        stdout: StdioCollector { onStreamFinished: { const [names, i] = text.trim().split("|"); root.layout = (names || "").split(",")[Number(i)]?.toUpperCase() ?? "" } } }
    Process { id: nextLayout; command: ["hyprctl", "switchxkblayout", "all", "next"]; onExited: keys.running = true }
    Timer { interval: 20000; running: true; repeat: true; onTriggered: { battery.running = true; if (root.since) still.running = true } }
    // another lock program can take over without a word; when that one has unlocked the screen, this one has to go too
    Process { id: still; command: ["sh", "-c", "hyprctl locked -j | grep -q false"]; onExited: code => { if (code === 0 && !root.open) Qt.exit(4) } }
    Timer { interval: 60000; running: true; repeat: true; onTriggered: sky.running = true }
    function switchLayout() { nextLayout.running = true }
    function readLayout() { keys.running = true }

    // --- the password goes to the system's own check: /etc/pam.d/aura-lock, which reports a wrong one at once, or hyprlock's
    property string check: "hyprlock"
    FileView { path: "/etc/pam.d/aura-lock"; printErrors: false; onLoaded: root.check = "aura-lock" }
    function submit() { if (typed === "") { look(true); return } if (checking || leaving) return; checking = true; note = ""; if (!pam.start()) giveUp() }
    PamContext { id: pam
        config: root.check
        onResponseRequiredChanged: if (responseRequired) respond(root.typed)
        onMessageChanged: {
            const wait = message.match(/\((\d+) minutes? left/)      // blocked after three wrong ones, then even the right one fails
            if (wait) root.note = `Too many wrong tries, wait ${wait[1]} min`
            else if (messageIsError && message) root.note = message
        }
        onCompleted: result => {
            root.checking = false; root.typed = ""
            if (result === PamResult.Success) root.leave()
            else if (result === PamResult.Error) root.giveUp()
            else { if (!root.note) root.note = "Wrong password"; root.wrong() }
        }
        onError: root.giveUp()
    }
    // --- face: only if it is set up (/etc/pam.d/aura-face). Never right after locking, because then the user still sits there.
    // Three looks after a key or the touchpad was touched, then the password; Enter in the empty field looks again.
    property bool faceReady: false
    property bool looking: false
    property real since: 0
    property real looked: 0
    property int looks: 0
    FileView { path: "/etc/pam.d/aura-face"; printErrors: false; onLoaded: root.faceReady = true }
    function look(asked) {
        const now = Date.now()
        if (now - looked > 60000) looks = 0
        if (!faceReady || looking || checking || leaving || !since || now - since < 3000 || (!asked && (looks > 2 || now - looked < 1500))) return
        looks++; looking = true; note = ""; if (!face.start()) looking = false
    }
    PamContext { id: face
        config: "aura-face"
        onCompleted: result => { root.looking = false; root.looked = Date.now(); if (result === PamResult.Success) root.leave() }
        onError: { root.looking = false; root.looked = Date.now() }
    }
    function giveUp() { Qt.exit(3) }      // the screen stays locked, aura-lock lets hyprlock take over

    // --- lock as soon as the pictures of the screens are there
    Process { running: true; command: ["sh", "-c", "i=0; while [ ! -e \"$AURA_LOCK_DIR/shot\" ] && [ $i -lt 60 ]; do sleep .01; i=$((i+1)); done"]
        onExited: root.ready = true }
    WlSessionLock { id: lock
        locked: root.ready
        onSecureChanged: if (secure) { root.since = Date.now(); mark.running = true }
        WlSessionLockSurface { id: surface
            color: "#05060b"
            Face { anchors.fill: parent; lock: root; screenName: surface.screen?.name ?? "" }
        }
    }
    Process { id: mark; command: ["sh", "-c", "touch \"$AURA_LOCK_DIR/locked\""] }

    // --- unlock: a copy of the lock screen waits below the real one, then burns away over the desktop, which already takes input
    property bool open: false
    property int copies: 0
    property int burnt: 0
    function leave() { if (leaving) return; leaving = true; late.start() }
    function free() { if (open) return; open = true; lock.locked = false; done.running = true }
    onCopiesChanged: if (copies >= Quickshell.screens.length) free()
    onBurntChanged: if (burnt >= Quickshell.screens.length) Qt.quit()
    Timer { id: late; interval: 700; onTriggered: root.free() }
    Process { id: done; command: ["sh", "-c", "touch \"$AURA_LOCK_DIR/unlocked\""]; onExited: end.start() }
    Timer { id: end; interval: 1800; onTriggered: Qt.quit() }
    Variants { model: root.leaving ? Quickshell.screens : []
        PanelWindow { id: over
            required property var modelData
            screen: modelData
            anchors { left: true; right: true; top: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "aura-lock"
            mask: Region {}
            color: "transparent"
            Face { id: picture; anchors.fill: parent; lock: root; still: true; screenName: over.modelData.name }
            ShaderEffectSource { id: copy; sourceItem: picture; hideSource: true; live: false; visible: false }
            Burn { id: fire; anchors.fill: parent; source: copy; running: root.open; duration: 700; onFinished: root.burnt++ }
            property bool drawn: false
            Connections { target: fire.Window.window; enabled: !over.drawn; function onFrameSwapped() { over.drawn = true; root.copies++ } }
        }
    }
}
