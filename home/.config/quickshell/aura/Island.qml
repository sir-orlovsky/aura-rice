import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets

// The middle of the bar. Rests as a clock, turns into whatever is happening, and opens into the hub or the app menu.
Item {
    id: root
    required property string screenName
    property string mode: ""
    property var event: null
    property bool quiet: false                  // over a fullscreen app: only volume and brightness
    property bool leaving: false
    readonly property bool level: event?.kind === "level" && !leaving
    readonly property bool mine: Shell.here === screenName
    readonly property string view: mode !== "" ? mode : event ? (event.kind === "note" ? "note" : "event") : "rest"
    readonly property var size: ({
        rest: [Theme.even(rest.width + 32), Theme.bar], event: [Math.min(560, Theme.even(happening.width + 32)), 40], note: [432, 72], hub: [824, 416], launcher: [656, 472]
    })[view]
    property real radius: Math.min(height / 2, view === "hub" || view === "launcher" ? Theme.panel : 24)
    width: size[0]; height: size[1]
    Behavior on width { Spring { spring: 3.6; damping: .34; epsilon: .3 } }
    Behavior on height { Spring { spring: 3.6; damping: .36; epsilon: .3 } }

    Connections {
        target: Sys
        enabled: root.mine
        function onSay(event) {
            if (root.mode !== "" || (root.quiet && event.kind !== "level")) return
            root.leaving = false
            root.event = event
            over.interval = event.hold ?? 1500
            over.restart()
        }
    }
    Timer {
        id: over
        onTriggered: {
            if (noteHover.hovered) restart()
            else if (root.quiet && !root.leaving) { root.leaving = true; interval = 200; restart() }      // fades out first, or the clock would flash up
            else { root.event = null; root.leaving = false }
        }
    }
    onModeChanged: if (mode !== "") { event = null; leaving = false }

    Glass {
        anchors.fill: parent
        radius: root.radius
        glow: root.view === "rest" ? .28 : .34
        live: root.event !== null || Sys.busy !== ""
        endless: Sys.busy !== ""
        tone: root.event?.color ?? Sys.busyColor ?? Theme.a1
        tone2: root.event?.color ?? Sys.busyColor ?? Theme.a2
    }

    MouseArea { anchors.fill: parent; enabled: root.mode !== "" }      // an empty spot in the open panel is not "somewhere else"

    component Face: Item {      // one state of the island; faces swap by growing in and shrinking out
        property bool on: false
        anchors.centerIn: parent
        opacity: on ? 1 : 0
        scale: on ? 1 : .82
        visible: opacity > .01
        Behavior on opacity { NumberAnimation { duration: on ? 190 : 90; easing.type: Easing.OutCubic } }
        Behavior on scale { Spring { spring: 4.5; damping: .36 } }
    }

    Item {
        anchors.fill: parent
        clip: true

        Face {
            id: rest
            on: root.view === "rest"
            width: restRow.width; height: Theme.bar
            Row {
                id: restRow
                height: parent.height; spacing: 8
                Bars { visible: Sys.playing; anchors.verticalCenter: parent.verticalCenter }
                Spinner { visible: Sys.busy !== ""; color: Sys.busyColor ?? Theme.a1; anchors.verticalCenter: parent.verticalCenter }
                Label { visible: Sys.busy !== ""; height: parent.height; text: Sys.busy; font.pixelSize: Theme.body }
                Label { height: parent.height; text: Qt.formatDateTime(clock.date, "HH:mm"); font.pixelSize: Theme.title; font.weight: 600; font.features: ({ tnum: 1 }) }
                Label { visible: Sys.busy === ""; height: parent.height; text: Qt.locale("en_GB").toString(clock.date, "ddd d MMM"); font.pixelSize: Theme.body; color: Theme.muted }
            }
        }

        Face {
            id: happening
            on: root.view === "event"
            property var e: null
            Connections { target: root; function onEventChanged() { if (root.event && root.event.kind !== "note") happening.e = root.event } }
            width: eventRow.width; height: 40
            Row {
                id: eventRow
                height: parent.height; spacing: 12
                Sym { height: parent.height; name: happening.e?.icon ?? ""; size: 20; color: happening.e?.color ?? Theme.a1 }
                Rectangle {
                    visible: !!happening.e?.badge
                    anchors.verticalCenter: parent.verticalCenter
                    width: badge.implicitWidth + 14; height: 22; radius: 8; color: Theme.ink
                    Label { id: badge; anchors.centerIn: parent; text: happening.e?.badge ?? ""; color: "#0a0c12"; font.weight: 700; font.pixelSize: Theme.body }
                }
                Label { visible: happening.e?.kind === "text"; height: parent.height; text: happening.e?.text ?? ""; width: Math.min(implicitWidth, 440) }
                Item {
                    visible: happening.e?.kind === "level"
                    anchors.verticalCenter: parent.verticalCenter
                    width: 190; height: 6
                    Rectangle { anchors.fill: parent; radius: 3; color: Theme.hover }
                    Rectangle {
                        height: parent.height; radius: 3
                        width: Math.max(6, parent.width * (happening.e?.value ?? 0))
                        Behavior on width { Spring { spring: 5; damping: .42 } }
                        gradient: AuraGradient {}
                    }
                }
                Label { visible: happening.e?.kind === "level"; height: parent.height; width: 30; horizontalAlignment: Text.AlignRight; text: Math.round((happening.e?.value ?? 0) * 100); font.features: ({ tnum: 1 }); font.weight: 600 }
            }
        }

        Face {
            on: root.view === "note"
            width: 432; height: 72
            property var note: null
            id: noteFace
            Connections { target: root; function onEventChanged() { if (root.event?.kind === "note") noteFace.note = root.event.note } }
            NoteCard { anchors.fill: parent; anchors.margins: 4; note: noteFace.note; plain: true; onDone: root.event = null }
            HoverHandler { id: noteHover }
        }

        Loader {
            anchors.centerIn: parent
            active: root.mode === "hub" || opacity > .01
            focus: root.mode === "hub"
            visible: root.mode !== "launcher"      // typing goes straight to the app search
            opacity: root.mode === "hub" ? 1 : 0
            scale: root.mode === "hub" ? 1 : .86
            Behavior on opacity { NumberAnimation { duration: root.mode === "hub" ? 260 : 110 } }
            Behavior on scale { Spring { spring: 4; damping: .4 } }
            sourceComponent: Hub {}
        }
        Loader {
            anchors.centerIn: parent
            active: root.mode === "launcher" || opacity > .01
            focus: root.mode === "launcher"
            opacity: root.mode === "launcher" ? 1 : 0
            scale: root.mode === "launcher" ? 1 : .86
            Behavior on opacity { NumberAnimation { duration: root.mode === "launcher" ? 220 : 110 } }
            Behavior on scale { Spring { spring: 4; damping: .4 } }
            sourceComponent: Launcher {}
        }
    }

    // Pointing at the clock for a moment opens the hub, leaving closes it again. A click or the Super key keeps it open.
    HoverHandler { id: pointer; margin: Theme.gap; onHoveredChanged: { if (hovered) { leave.stop(); stay.restart() } else { stay.stop(); leave.restart() } } }
    Timer { id: stay; interval: 180; onTriggered: if (pointer.hovered && root.view !== "note") Shell.point(root.screenName) }
    Timer { id: leave; interval: 320; onTriggered: if (!pointer.hovered && Shell.peek && root.mode !== "") Shell.close() }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    MouseArea { anchors.fill: parent; enabled: root.view === "rest" || root.view === "event"; onClicked: Shell.toggle("hub"); onWheel: wheel => { stay.stop(); Sys.setVolume(Sys.volume + wheel.angleDelta.y / 120 * .05) } }
}
