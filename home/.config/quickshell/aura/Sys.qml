pragma Singleton
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.Notifications

// The state of the laptop. Whatever changes is announced once through say(); the island turns it into motion.
// Everything here waits for events; the only things that poll run while the hub is open.
Singleton {
    id: root
    signal say(var event)              // { kind, icon, text, value, color, hold }
    property bool armed: false         // stay quiet about the state found at start
    Timer { interval: 2500; running: true; onTriggered: root.armed = true }
    function tell(event) { if (armed) say(event) }

    // sound
    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
    readonly property var sink: Pipewire.defaultAudioSink?.audio ?? null
    readonly property real volume: sink?.volume ?? 0
    readonly property bool muted: sink?.muted ?? false
    readonly property bool micMuted: Pipewire.defaultAudioSource?.audio?.muted ?? false
    readonly property string volumeIcon: muted ? "speaker_mute" : volume < .01 ? "speaker_0" : volume < .5 ? "speaker_1" : "speaker_2"
    function setVolume(v) { if (sink) { sink.muted = false; sink.volume = Math.max(0, Math.min(1, v)) } }
    onVolumeChanged: tell({ kind: "level", icon: volumeIcon, value: Math.min(1, volume) })
    onMutedChanged: tell({ kind: "level", icon: volumeIcon, value: muted ? 0 : Math.min(1, volume) })
    onMicMutedChanged: tell({ kind: "text", icon: micMuted ? "mic_off" : "mic", text: micMuted ? "Microphone off" : "Microphone on" })

    // screen brightness
    property string backlight: ""
    property real brightnessMax: 0
    property real brightness: -1
    Process {
        running: true
        command: ["sh", "-c", "for d in /sys/class/backlight/*; do [ -e $d/brightness ] && echo $d $(cat $d/max_brightness); break; done"]
        stdout: SplitParser { onRead: line => { const p = line.split(" "); root.brightnessMax = +p[1]; root.backlight = p[0] } }
    }
    FileView {
        id: light
        path: root.backlight ? root.backlight + "/brightness" : ""
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const now = +text() / root.brightnessMax
            if (root.brightness >= 0 && Math.abs(now - root.brightness) > .004) root.tell({ kind: "level", icon: "weather_sunny", value: now })
            root.brightness = now
        }
    }
    function setBrightness(v) { Quickshell.execDetached(["brightnessctl", "-q", "set", Math.round(Math.max(.03, Math.min(1, v)) * 100) + "%"]) }

    // battery
    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery?.isLaptopBattery ?? false
    readonly property int charge: Math.round((battery?.percentage ?? 0) * 100)
    readonly property bool plugged: !UPower.onBattery
    onPluggedChanged: tell({ kind: "text", icon: plugged ? "battery_charge" : "battery_5", text: plugged ? `Charging  ${charge}%` : `On battery  ${charge}%`, color: plugged ? Theme.good : undefined, hold: 2600 })
    onChargeChanged: if (!plugged && (charge === 15 || charge === 7)) tell({ kind: "text", icon: "battery_warning", text: `${charge}% left, plug in`, color: Theme.bad, hold: 6000 })

    // connections
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var network: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property bool wired: Networking.devices.values.some(d => d.type !== DeviceType.Wifi && d.connected)
    readonly property string networkIcon: wired ? "plug_connected" : !network ? "wifi_off" : network.signalStrength > .7 ? "wifi_1" : network.signalStrength > .45 ? "wifi_2" : network.signalStrength > .2 ? "wifi_3" : "wifi_4"
    readonly property string networkName: network?.name ?? (wired ? "Cable" : "")
    onNetworkNameChanged: netSettle.restart()
    property string networkTold: ""
    Timer { id: netSettle; interval: 900; onTriggered: {
        if (root.networkTold !== root.networkName) root.tell({ kind: "text", icon: root.networkIcon, text: root.networkName || "Offline" })
        root.networkTold = root.networkName
    } }
    readonly property var blue: Bluetooth.defaultAdapter
    readonly property var blueDevices: Bluetooth.devices.values.filter(d => d.connected)
    property int blueCount: blueDevices.length
    property int blueTold: 0
    onBlueCountChanged: {
        if (blueCount > blueTold) tell({ kind: "text", icon: "bluetooth_connected", text: blueDevices[blueCount - 1].name + (blueDevices[blueCount - 1].batteryAvailable ? `  ${Math.round(blueDevices[blueCount - 1].battery * 100)}%` : "") })
        else if (blueCount < blueTold) tell({ kind: "text", icon: "bluetooth", text: "Bluetooth device disconnected" })
        blueTold = blueCount
    }

    // keyboard language
    property string layout: ""
    readonly property var layouts: ({ "German (Switzerland)": ["CH", "Deutsch (Schweiz)"], "Russian": ["RU", "Русский"], "English (US)": ["US", "English (US)"] })
    readonly property string layoutCode: layouts[layout]?.[0] ?? layout.slice(0, 2).toUpperCase()
    // Every device with keys has a layout of its own, even the receiver of a mouse, and one that was just plugged in starts with the first layout
    // and counts as the main keyboard at once. A switch changes all of them together. So if they differ, one is new, and it has to follow the others.
    property int layoutIndex: -1
    Process {
        id: keyboards
        running: true
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = JSON.parse(text).keyboards.filter(k => !k.name.startsWith("hl-virtual")), at = i => all.find(k => k.active_layout_index === i)
                if (!all.length) return
                const same = all.every(k => k.active_layout_index === all[0].active_layout_index)
                const used = same ? all[0] : at(root.layoutIndex) ?? all.find(k => k.main) ?? all[0]
                if (!same) Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", String(used.active_layout_index)])
                const before = root.layout, name = used.active_keymap
                root.layoutIndex = used.active_layout_index
                root.layout = name
                if (before && before !== name) root.tell({ kind: "text", icon: "keyboard", badge: root.layoutCode, text: root.layouts[name]?.[1] ?? name })
            }
        }
    }
    Timer { id: settled; interval: 40; onTriggered: keyboards.running = true }
    function nextLayout() { Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]) }
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === "activelayout") settled.restart() }
    }

    // music
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    readonly property bool playing: player?.isPlaying ?? false
    property var bars: [0, 0, 0, 0, 0, 0, 0, 0]
    readonly property string track: player ? player.trackTitle : ""
    onTrackChanged: trackSettle.restart()
    Timer { id: trackSettle; interval: 500; onTriggered: if (root.playing && root.track) root.tell({ kind: "text", icon: "music_note_2", text: root.track + (root.player.trackArtist ? "  ·  " + root.player.trackArtist : ""), hold: 2600 }) }
    // The bars listen to the output the player really uses, which need not be the default one.
    readonly property string heard: {
        const who = (player?.identity ?? "").toLowerCase(), out = Pipewire.linkGroups.values.filter(g => g.source?.isStream && g.target?.isSink && !g.target.isStream)
        const mine = out.find(g => { const n = (g.source.name ?? "").toLowerCase(); return who && n && (who.includes(n) || n.includes(who)) })
        return (mine ?? out[0])?.target.name ?? Pipewire.defaultAudioSink?.name ?? ""
    }
    Instantiator {      // a new one for another output; it also ends when this shell does
        model: root.playing && root.heard ? [root.heard] : []
        delegate: Process {
            required property string modelData
            running: true
            command: ["sh", "-c", 'f=$XDG_RUNTIME_DIR/aura-cava.conf; { cat "$1"; printf "[input]\\nmethod = pulse\\nsource = %s.monitor\\n" "$2"; } > "$f"; exec setpriv --pdeathsig TERM cava -p "$f"', "sh", Quickshell.shellPath("cava.conf"), modelData]
            stdout: SplitParser { onRead: line => root.bars = line.split(";", 8).map(v => +v / 100) }
        }
        onObjectRemoved: root.bars = [0, 0, 0, 0, 0, 0, 0, 0]
    }

    // things that take a while
    FolderListModel { id: pac; folder: "file:///var/lib/pacman"; nameFilters: ["db.lck"]; showDirs: false }
    FolderListModel { id: down; folder: "file://" + Quickshell.env("HOME") + "/Downloads"; nameFilters: ["*.part", "*.crdownload"]; showDirs: false }
    readonly property bool installing: pac.count > 0
    readonly property int downloads: down.count
    readonly property string busy: installing && pacDoing ? pacDoing : downloads > 0 ? (downloads > 1 ? `${downloads} downloads` : "Downloading") : ""
    onInstallingChanged: { pacDoing = ""; pacLook.createObject(root, { begins: installing }) }
    property string pacDoing: ""
    readonly property var busyColor: ({ Uninstalling: Theme.bad, Updating: Theme.news })[busy]
    property string pacSeen: ""
    // pacman's own log says what it was asked to do and what it really did. Cancelled or nothing to do: no message.
    Component {
        id: pacLook
        Process {
            property bool begins: false
            running: true
            command: ["awk", '/\\[PACMAN\\] Running/ { run = $0 } /\\[ALPM\\] transaction started/ { did = "" } /\\[ALPM\\] (re)?installed |\\[ALPM\\] downgraded / { did = did "new " } /\\[ALPM\\] upgraded / { did = did "up " } /\\[ALPM\\] transaction completed/ { last = $1 NR; what = did; by = run } END { print last; print what; print by; print run }', "/var/log/pacman.log"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const [last, what, by, run] = text.split("\n")
                    // "-u" without the name of an app: everything gets updated, also when that brings a few new parts along
                    const all = line => / (-[a-zA-Z]*u|--sysupgrade)/.test(line) && !/ [^-\s]/.test(line.replace(/.*?pacman/, "").replace(/ --config \S+/, ""))
                    if (begins) { if (root.installing) root.pacDoing = / (-[a-z]*R|--remove)/.test(run) ? "Uninstalling" : all(run) ? "Updating" : "Installing"; return }
                    Shell.found = ({})      // new apps, new icons
                    if (last !== root.pacSeen && root.pacSeen) root.tell(Object.assign({ kind: "text" },
                        !what ? { icon: "delete", text: "Uninstalled", color: Theme.bad }
                        : all(by) || !what.includes("new") ? { icon: "arrow_sync", text: "Updated", color: Theme.news }
                        : { icon: "checkmark", text: "Installed", color: Theme.good }))
                    root.pacSeen = last
                }
            }
            onExited: destroy()
        }
    }
    Component.onCompleted: pacLook.createObject(root)
    property int downloadsTold: 0
    onDownloadsChanged: { if (downloads < downloadsTold && downloads === 0) tell({ kind: "text", icon: "checkmark", text: "Download finished", color: Theme.good }); downloadsTold = downloads }

    // notifications
    property bool quiet: false
    readonly property var notes: server.trackedNotifications.values
    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: note => {
            if (note.hints["x-canonical-private-synchronous"] !== undefined) return   // volume and the like: the island shows it itself
            note.tracked = true
            if (note.urgency === NotificationUrgency.Critical) root.announce(note, Theme.bad)
            else if (!root.quiet) look.createObject(root, { note: note })
        }
    }
    function announce(note, color) { if (note) say({ kind: "note", note: note, color: color, hold: 5000 }) }
    // A message from the app that is in use right now is not announced, it only waits in the hub.
    // Terminals and browsers know better which window or page it is about, so they decide on their own.
    Component {
        id: look
        Process {
            property var note
            running: true
            command: ["hyprctl", "-j", "--batch", "activewindow ; locked"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const pid = Number(text.match(/"pid": (\d+)/)?.[1] ?? 0), app = (text.match(/"class": "([^"]*)"/)?.[1] ?? "").toLowerCase()
                    const from = Number(note?.hints["sender-pid"] ?? 0), names = [note?.desktopEntry, note?.appName].map(n => (n ?? "").toLowerCase())
                    const own = from ? from === pid : app !== "" && !["kitty", "firefox"].includes(app) && names.includes(app)
                    if (!own || /"locked": true/.test(text)) root.announce(note)
                }
            }
            onExited: destroy()
        }
    }
    function clearNotes() { for (const n of [...notes]) n.dismiss() }

    // switches
    property bool awake: false
    property bool night: false
    Process { id: nightCheck; running: true; command: ["systemctl", "--user", "-q", "is-active", "night-light.service"]; onExited: code => root.night = code === 0 }
    Connections { target: Shell; function onModeChanged() { if (Shell.mode === "hub") nightCheck.running = true } }     // the timer or Super+N may have changed it
    function toggleNight() {
        night = !night
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/night-light", night ? "on" : "off"])
    }

    // load, only while somebody looks at it
    property real cpu: 0
    property real ram: 0
    property real heat: 0     // processor, in degrees; 0 = no sensor found
    property var last: [0, 0]
    readonly property bool watching: Shell.mode === "hub"
    FileView {
        id: stat; path: "/proc/stat"; preload: root.watching
        onLoaded: {
            const n = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number), total = n.slice(0, 8).reduce((a, b) => a + b, 0), idle = n[3] + n[4]
            if (root.last[0]) root.cpu = Math.max(0, 1 - (idle - root.last[1]) / Math.max(1, total - root.last[0]))
            root.last = [total, idle]
        }
    }
    FileView {
        id: mem; path: "/proc/meminfo"; preload: root.watching
        onLoaded: { const m = k => +(text().match(new RegExp(k + ":\\s+(\\d+)"))?.[1] ?? 0); root.ram = 1 - m("MemAvailable") / Math.max(1, m("MemTotal")) }
    }
    Process {     // the number of the sensor changes between starts, its name does not (Intel, AMD)
        running: true
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do read -r n < $h/name; case $n in coretemp|k10temp|zenpower) echo $h/temp1_input; exit;; esac; done"]
        stdout: StdioCollector { onStreamFinished: sensor.path = text.trim() }
    }
    FileView { id: sensor; preload: root.watching; onLoaded: root.heat = Number(text()) / 1000 }
    Timer { interval: 1200; repeat: true; triggeredOnStart: true; running: root.watching; onTriggered: { stat.reload(); mem.reload(); if (sensor.path) sensor.reload() } }
}
