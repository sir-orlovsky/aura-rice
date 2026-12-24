import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Networking

// Everything about right now: day and calendar, music and switches, notifications.
Item {
    id: root
    width: 820; height: 404
    focus: true
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) Shell.close()
        else if (event.text.trim() && event.text >= " " && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) { Shell.typed += event.text; Shell.mode = "launcher" }
        else return
        event.accepted = true
    }
    SystemClock { id: clock; precision: SystemClock.Seconds }

    // --- time and calendar
    Item {
        id: day
        x: 24; y: 22; width: 220; height: parent.height - 44
        Row {
            id: big
            spacing: 2
            Label { text: Qt.formatDateTime(clock.date, "HH"); font.pixelSize: 62; font.weight: 600; font.features: ({ tnum: 1 }) }
            Label { text: ":"; font.pixelSize: 54; font.weight: 300; color: Theme.a1 }
            Label { text: Qt.formatDateTime(clock.date, "mm"); font.pixelSize: 62; font.weight: 300; font.features: ({ tnum: 1 }) }
        }
        Label { id: date; anchors.top: big.bottom; anchors.topMargin: -4; text: Qt.locale("en_GB").toString(clock.date, "dddd, d MMMM"); color: Theme.muted }
        Item {
            id: calendar
            anchors { top: date.bottom; topMargin: 20; left: parent.left; right: parent.right; bottom: parent.bottom }
            property int shift: 0
            readonly property date month: new Date(clock.date.getFullYear(), clock.date.getMonth() + shift, 1)
            readonly property int lead: (month.getDay() + 6) % 7
            readonly property int days: new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate()
            Label { id: name; height: 26; text: Qt.locale("en_GB").toString(calendar.month, "MMMM yyyy"); font.weight: 600 }
            Tap { anchors.right: next.left; implicitWidth: 26; implicitHeight: 26; sym: "chevron_left"; size: 15; onTapped: calendar.shift-- }
            Tap { id: next; anchors.right: parent.right; implicitWidth: 26; implicitHeight: 26; sym: "chevron_right"; size: 15; onTapped: calendar.shift++ }
            Grid {
                anchors { top: name.bottom; topMargin: 6 }
                columns: 7
                Repeater { model: ["M", "T", "W", "T", "F", "S", "S"]; Label { required property string modelData; width: 31; height: 24; horizontalAlignment: Text.AlignHCenter; text: modelData; font.pixelSize: 11; color: Theme.muted } }
                Repeater {
                    model: 42
                    Rectangle {
                        required property int index
                        readonly property int n: index - calendar.lead + 1
                        readonly property bool today: calendar.shift === 0 && n === clock.date.getDate()
                        width: 31; height: 27; radius: 10; color: "transparent"
                        Rectangle { visible: parent.today; anchors.centerIn: parent; width: 26; height: 26; radius: 9
                            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.a1 } GradientStop { position: 1; color: Theme.a2 } } }
                        Label { anchors.centerIn: parent; text: parent.n > 0 && parent.n <= calendar.days ? parent.n : ""; font.pixelSize: 13; font.weight: parent.today ? 700 : 500
                            color: parent.today ? "#0a0c12" : parent.index % 7 > 4 ? Theme.muted : Theme.ink }
                    }
                }
            }
        }
    }

    // --- music, sliders, switches
    Column {
        id: controls
        x: 268; y: 22; width: 268; spacing: 9
        Rectangle {
            width: parent.width; height: 92; radius: 22; color: Theme.faint
            ClippingRectangle {
                id: cover
                x: 11; anchors.verticalCenter: parent.verticalCenter; width: 70; height: 70; radius: 16; color: Theme.faint
                Image { id: art; anchors.fill: parent; source: Sys.player?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(140, 140) }
                Sym { anchors.centerIn: parent; visible: art.status !== Image.Ready; name: "music_note_2"; size: 26; color: Theme.muted }
            }
            Column {
                anchors { left: cover.right; leftMargin: 13; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 1
                Label { width: parent.width; text: Sys.track || "Nothing playing"; font.weight: 600 }
                Label { width: parent.width; text: Sys.player?.trackArtist || (Sys.player ? "" : "Music and videos show up here"); font.pixelSize: 11; color: Theme.muted }
                Row {
                    visible: !!Sys.player
                    x: -7
                    Tap { sym: "previous"; onTapped: Sys.player.previous() }
                    Tap { sym: Sys.playing ? "pause" : "play"; onTapped: Sys.player.togglePlaying() }
                    Tap { sym: "next"; onTapped: Sys.player.next() }
                    Item { width: 12; height: 1 }
                    Bars { visible: Sys.playing; size: 20; anchors.verticalCenter: parent.verticalCenter }
                }
            }
        }
        Slider { width: parent.width; sym: Sys.volumeIcon; value: Sys.muted ? 0 : Sys.volume; onMoved: to => Sys.setVolume(to); onPressedIcon: Sys.sink.muted = !Sys.muted }
        Slider { width: parent.width; visible: Sys.brightness >= 0; sym: "weather_sunny"; value: Math.max(0, Sys.brightness); onMoved: to => Sys.setBrightness(to) }
        Grid {
            columns: 2; spacing: 9
            readonly property real w: (controls.width - 9) / 2
            Switch { width: parent.w; sym: Sys.networkIcon; label: "Wi-Fi"; detail: Sys.networkName || (Networking.wifiEnabled ? "Not connected" : "Off"); on: Networking.wifiEnabled; onTapped: Networking.wifiEnabled = !Networking.wifiEnabled; onMore: Quickshell.execDetached(["nm-connection-editor"]) }
            Switch { width: parent.w; sym: Sys.blueCount ? "bluetooth_connected" : "bluetooth"; label: "Bluetooth"; detail: Sys.blueCount ? Sys.blueDevices[0].name : Sys.blue?.enabled ? "On" : "Off"; on: Sys.blue?.enabled ?? false; onTapped: if (Sys.blue) Sys.blue.enabled = !Sys.blue.enabled; onMore: Quickshell.execDetached(["blueman-manager"]) }
            Switch { width: parent.w; sym: "alert_off"; label: "Quiet"; detail: Sys.quiet ? "Notifications wait" : "Off"; on: Sys.quiet; onTapped: Sys.quiet = !Sys.quiet }
            Switch { width: parent.w; sym: "weather_moon"; label: "Night light"; detail: Sys.night ? "Warm screen" : "Off"; on: Sys.night; onTapped: Sys.toggleNight() }
        }
        Row {
            spacing: 0
            width: parent.width
            Repeater {
                model: [["lock_closed", "Lock", ["loginctl", "lock-session"]], ["drink_coffee", "Keep awake", null], ["sleep", "Sleep", ["systemctl", "suspend"]], ["arrow_counterclockwise", "Restart", ["systemctl", "reboot"]], ["power", "Shut down", ["systemctl", "poweroff"]]]
                delegate: Item {
                    id: act
                    required property var modelData
                    readonly property bool hold: modelData[0] === "power" || modelData[0] === "arrow_counterclockwise"
                    width: controls.width / 5; height: 44
                    Tap {
                        id: b
                        anchors.horizontalCenter: parent.horizontalCenter
                        implicitWidth: 40; implicitHeight: 40; size: 20
                        sym: act.modelData[0]
                        on: act.modelData[2] === null && Sys.awake
                        tint: act.hold && sure.running ? Theme.bad : Theme.ink
                        onTapped: {
                            if (!act.modelData[2]) { Sys.awake = !Sys.awake; hint.show(Sys.awake ? "Screen stays on" : "Screen may sleep again"); return }
                            if (act.hold && !sure.running) { sure.restart(); hint.show(act.modelData[1] + "? Press again"); return }
                            Shell.close(); Quickshell.execDetached(act.modelData[2])
                        }
                    }
                    Timer { id: sure; interval: 3000 }
                }
            }
        }
    }

    // --- notifications and load
    Item {
        x: 560; y: 22; width: 236; height: parent.height - 44
        Label { id: title; height: 26; text: Sys.notes.length ? `Notifications  ${Sys.notes.length}` : "Notifications"; font.weight: 600 }
        Tap { anchors.right: parent.right; y: -2; visible: Sys.notes.length > 0; sym: "delete"; size: 16; onTapped: Sys.clearNotes() }
        ListView {
            id: list
            anchors { top: title.bottom; topMargin: 8; left: parent.left; right: parent.right; bottom: gauges.top; bottomMargin: 12 }
            clip: true; spacing: 7
            model: ScriptModel { values: [...Sys.notes].reverse() }
            delegate: NoteCard { required property var modelData; width: list.width; note: modelData }
            add: Transition { NumberAnimation { properties: "opacity"; from: 0; to: 1; duration: 200 } }
            remove: Transition { ParallelAnimation { NumberAnimation { property: "opacity"; to: 0; duration: 160 } NumberAnimation { property: "x"; to: 80; duration: 200; easing.type: Easing.InCubic } } }
            displaced: Transition { SpringAnimation { property: "y"; spring: 4; damping: .4 } }
            Label { anchors.centerIn: parent; visible: list.count === 0; text: Sys.quiet ? "Quiet is on" : "All caught up"; color: Theme.muted; font.pixelSize: 13 }
        }
        Column {
            id: gauges
            anchors.bottom: parent.bottom
            width: parent.width; spacing: 9
            Repeater {
                model: [["Processor", Sys.cpu, Sys.heat], ["Memory", Sys.ram, 0]]
                delegate: Item {
                    id: gauge
                    required property var modelData
                    width: gauges.width; height: 20
                    Label { text: gauge.modelData[0]; font.pixelSize: 12; color: Theme.muted }
                    Label { anchors { right: parent.right; rightMargin: 40 } visible: gauge.modelData[2] > 0; text: Math.round(gauge.modelData[2]) + "°C"; font.pixelSize: 12; font.features: ({ tnum: 1 }) }
                    Label { anchors.right: parent.right; text: Math.round(gauge.modelData[1] * 100) + "%"; font.pixelSize: 12; font.features: ({ tnum: 1 }) }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 3; radius: 2; color: Theme.faint
                        Rectangle { height: 3; radius: 2; color: gauge.modelData[1] > .85 ? Theme.warn : Theme.a2; width: parent.width * gauge.modelData[1]; Behavior on width { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } } } }
                }
            }
        }
    }

    Rectangle {     // one short line of feedback for the buttons
        id: hint
        function show(what) { hintText.text = what; hide.restart() }
        anchors { bottom: parent.bottom; bottomMargin: 2; horizontalCenter: controls.horizontalCenter }
        width: hintText.implicitWidth + 24; height: 24; radius: 12; color: Theme.ink
        opacity: hide.running ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 140 } }
        Label { id: hintText; anchors.centerIn: parent; color: "#0a0c12"; font.pixelSize: 12; font.weight: 600 }
        Timer { id: hide; interval: 2600 }
    }
}
