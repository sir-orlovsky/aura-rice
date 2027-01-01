import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Networking

// Everything about right now: day and calendar, music and switches, notifications.
Item {
    id: root
    width: 824; height: 416      // three columns, all from y 24 to the same line at the bottom
    focus: true
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) Shell.close()
        else if (event.text.trim() && event.text >= " " && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) { Shell.typed += event.text; Shell.mode = "launcher" }
        else return
        event.accepted = true
    }
    SystemClock { id: clock; precision: SystemClock.Seconds }
    WheelHandler { onWheel: event => Sys.setVolume(Sys.volume + event.angleDelta.y / 120 * .05) }      // as on the clock

    // --- time and calendar: seven columns of 32; text starts where the numbers start
    Item {
        id: day
        x: 16; y: 24; width: 224; height: 368
        Row {
            id: big
            x: 6; height: 56
            Label { height: 56; text: Qt.formatDateTime(clock.date, "HH"); font.pixelSize: 60; font.weight: 600; font.features: ({ tnum: 1 }) }
            Label { height: 52; text: ":"; font.pixelSize: 52; font.weight: 300; color: Theme.a1 }
            Label { height: 56; text: Qt.formatDateTime(clock.date, "mm"); font.pixelSize: 60; font.weight: 300; font.features: ({ tnum: 1 }) }
        }
        Label { id: date; x: 8; y: 60; height: 20; text: Qt.locale("en_GB").toString(clock.date, "dddd, d MMMM"); color: Theme.muted }
        Item {
            id: calendar
            y: 120; width: parent.width; height: 248
            property int shift: 0
            readonly property date month: new Date(clock.date.getFullYear(), clock.date.getMonth() + shift, 1)
            readonly property int lead: (month.getDay() + 6) % 7
            readonly property int days: new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate()
            readonly property int daysBefore: new Date(month.getFullYear(), month.getMonth(), 0).getDate()
            Label { x: 8; height: 32; text: Qt.locale("en_GB").toString(calendar.month, "MMMM yyyy"); font.weight: 600 }
            Tap { x: 162; y: 2; sym: "chevron_left"; size: 16; onTapped: calendar.shift-- }
            Tap { x: 194; y: 2; sym: "chevron_right"; size: 16; onTapped: calendar.shift++ }
            Grid {
                y: 32; columns: 7
                Repeater { model: ["M", "T", "W", "T", "F", "S", "S"]; Label { required property string modelData; width: 32; height: 24; horizontalAlignment: Text.AlignHCenter; text: modelData; font.pixelSize: Theme.caption; color: Theme.muted } }
                Repeater {
                    model: 42
                    Item {
                        required property int index
                        readonly property int n: index - calendar.lead + 1
                        readonly property bool mine: n > 0 && n <= calendar.days
                        readonly property bool today: calendar.shift === 0 && n === clock.date.getDate()
                        width: 32; height: 32
                        Rectangle { visible: parent.today; x: 2; y: 2; width: 28; height: 28; radius: Theme.small; gradient: AuraGradient {} }
                        Label { anchors.fill: parent; horizontalAlignment: Text.AlignHCenter; text: parent.mine ? parent.n : parent.n < 1 ? parent.n + calendar.daysBefore : parent.n - calendar.days; font.weight: parent.today ? 700 : 500
                            color: parent.today ? "#0a0c12" : !parent.mine ? Qt.alpha(Theme.ink, .22) : parent.index % 7 > 4 ? Theme.muted : Theme.ink }
                    }
                }
            }
        }
    }

    // --- music, sliders, switches: 96 + 40 + 40 + 56 + 56 + 40, always 8 apart
    Column {
        id: controls
        x: 264; y: 24; width: 272; spacing: Theme.gap
        Rectangle {
            width: parent.width; height: 96; radius: Theme.tile; color: Theme.faint
            ClippingRectangle {
                id: cover
                x: 12; y: 12; width: 72; height: 72; radius: Theme.small; color: Theme.faint
                Image { id: art; anchors.fill: parent; source: Sys.player?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(144, 144) }
                Sym { anchors.centerIn: parent; visible: art.status !== Image.Ready; name: "music_note_2"; size: 24; color: Theme.muted }
            }
            Column {
                anchors { left: cover.right; leftMargin: 12; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                Label { width: parent.width; height: 20; text: Sys.track || "Nothing playing"; font.weight: 600 }
                Label { width: parent.width; height: 16; text: Sys.player?.trackArtist || (Sys.player ? "" : "Music shows up here"); font.pixelSize: Theme.caption; color: Theme.muted }
                Row {
                    visible: !!Sys.player
                    x: -5; topPadding: 4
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
            columns: 2; spacing: Theme.gap
            readonly property real w: (controls.width - Theme.gap) / 2
            Switch { width: parent.w; sym: Sys.networkIcon; label: "Wi-Fi"; detail: Sys.networkName || (Networking.wifiEnabled ? "Not connected" : "Off"); on: Networking.wifiEnabled; onTapped: Networking.wifiEnabled = !Networking.wifiEnabled; onMore: Quickshell.execDetached(["nm-connection-editor"]) }
            Switch { width: parent.w; sym: Sys.blueCount ? "bluetooth_connected" : "bluetooth"; label: "Bluetooth"; detail: Sys.blueCount ? Sys.blueDevices[0].name : Sys.blue?.enabled ? "On" : "Off"; on: Sys.blue?.enabled ?? false; onTapped: if (Sys.blue) Sys.blue.enabled = !Sys.blue.enabled; onMore: Quickshell.execDetached(["blueman-manager"]) }
            Switch { width: parent.w; sym: "alert_off"; label: "Quiet"; detail: Sys.quiet ? "Messages wait" : "Off"; on: Sys.quiet; onTapped: Sys.quiet = !Sys.quiet }
            Switch { width: parent.w; sym: "weather_moon"; label: "Night light"; detail: Sys.night ? "Warm screen" : "Off"; on: Sys.night; onTapped: Sys.toggleNight() }
        }
        Row {
            spacing: Theme.gap
            Repeater {
                model: [["lock_closed", "Lock", ["loginctl", "lock-session"]], ["drink_coffee", "Keep awake", null], ["sleep", "Sleep", ["systemctl", "suspend"]], ["arrow_counterclockwise", "Restart", ["systemctl", "reboot"]], ["power", "Shut down", ["systemctl", "poweroff"]]]
                delegate: Rectangle {
                    id: act
                    required property var modelData
                    readonly property bool hold: modelData[0] === "power" || modelData[0] === "arrow_counterclockwise"
                    readonly property bool on: modelData[2] === null && Sys.awake
                    width: 48; height: 40; radius: Theme.tile
                    color: on ? Theme.active : actArea.containsMouse ? Theme.hover : Theme.faint
                    scale: actArea.pressed ? .94 : 1
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on scale { SpringAnimation { spring: 6; damping: .3 } }
                    Sym { anchors.centerIn: parent; name: act.modelData[0]; size: 20; color: act.hold && sure.running ? Theme.bad : Theme.ink }
                    MouseArea {
                        id: actArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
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
        x: 560; y: 24; width: 240; height: 368
        Label { id: title; height: 24; text: "Notifications"; font.weight: 600 }
        Label { anchors { left: title.right; leftMargin: 8 } height: 24; visible: Sys.notes.length > 0; text: Sys.notes.length; color: Theme.muted }
        Tap { anchors { right: parent.right; rightMargin: 12 } y: -2; visible: Sys.notes.length > 0; sym: "delete"; size: 16; onTapped: Sys.clearNotes() }
        ListView {
            id: list
            anchors { top: title.bottom; topMargin: Theme.gap; left: parent.left; right: parent.right; bottom: gauges.top; bottomMargin: 16 }
            clip: true; spacing: Theme.gap
            model: ScriptModel { values: [...Sys.notes].reverse() }
            delegate: NoteCard { required property var modelData; width: list.width; note: modelData }
            add: Transition { NumberAnimation { properties: "opacity"; from: 0; to: 1; duration: 200 } }
            remove: Transition { ParallelAnimation { NumberAnimation { property: "opacity"; to: 0; duration: 160 } NumberAnimation { property: "x"; to: 80; duration: 200; easing.type: Easing.InCubic } } }
            displaced: Transition { SpringAnimation { property: "y"; spring: 4; damping: .4 } }
            Label { anchors.centerIn: parent; visible: list.count === 0; text: Sys.quiet ? "Quiet is on" : "All caught up"; color: Theme.muted }
        }
        Column {
            id: gauges
            anchors.bottom: parent.bottom
            width: parent.width; spacing: 16
            Repeater {
                model: [["Processor", Sys.cpu, Sys.heat], ["Memory", Sys.ram, 0]]
                delegate: Item {
                    id: gauge
                    required property var modelData
                    width: gauges.width; height: 24
                    Label { height: 16; text: gauge.modelData[0]; font.pixelSize: Theme.caption; color: Theme.muted }
                    Label { height: 16; anchors { right: parent.right; rightMargin: 44 } visible: gauge.modelData[2] > 0; text: Math.round(gauge.modelData[2]) + " °C"; font.pixelSize: Theme.caption; font.features: ({ tnum: 1 }) }
                    Label { height: 16; anchors.right: parent.right; text: Math.round(gauge.modelData[1] * 100) + " %"; font.pixelSize: Theme.caption; font.features: ({ tnum: 1 }) }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 4; radius: 2; color: Theme.faint
                        Rectangle { height: 4; radius: 2; color: gauge.modelData[1] > .85 ? Theme.warn : Theme.a1; width: Math.max(4, parent.width * gauge.modelData[1]); Behavior on width { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } } } }
                }
            }
        }
    }

    Rectangle {     // one short line of feedback for the buttons
        id: hint
        function show(what) { hintText.text = what; hide.restart() }
        anchors { bottom: parent.bottom; bottomMargin: 0; horizontalCenter: controls.horizontalCenter }
        width: hintText.implicitWidth + 24; height: 24; radius: 12; color: Theme.ink
        opacity: hide.running ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 140 } }
        Label { id: hintText; anchors.centerIn: parent; color: "#0a0c12"; font.pixelSize: Theme.caption; font.weight: 600 }
        Timer { id: hide; interval: 2600 }
    }
}
