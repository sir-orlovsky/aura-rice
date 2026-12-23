import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// Type to find an app, or a sum to work it out. The apps you open most come first.
FocusScope {
    id: root
    width: 640; height: 452
    focus: true
    property var used: ({})
    // The grid keeps its current item when the list changes, so the choice would slide away from the best match.
    function chooseFirst() { grid.currentIndex = 0 }
    onFoundChanged: Qt.callLater(chooseFirst)
    function takeTyped() { if (Shell.typed) { search.insert(search.length, Shell.typed); Shell.typed = "" } }
    Component.onCompleted: takeTyped()
    Connections { target: Shell; function onTypedChanged() { root.takeTyped() } }
    FileView { id: memory; path: Quickshell.statePath("apps.json"); blockLoading: true; printErrors: false; onLoaded: { try { root.used = JSON.parse(text()) } catch (e) {} } }

    readonly property string sum: {
        const t = search.text.trim().replace(/,/g, ".").replace(/[x×]/g, "*").replace(/÷/g, "/").replace(/\^/g, "**")
        if (!/^[\d\s.()+*/%-]+$/.test(t) || !/\d\s*[-+*/%]/.test(t)) return ""
        try { const v = new Function("return (" + t + ")")(); return typeof v === "number" && isFinite(v) ? String(+v.toPrecision(12)) : "" } catch (e) { return "" }
    }
    readonly property var found: {
        const q = search.text.trim().toLowerCase()
        const score = e => {
            const name = e.name.toLowerCase()
            if (!q) return 1
            if (name.startsWith(q)) return 5
            if (name.split(/[\s-]+/).some(w => w.startsWith(q))) return 4
            if (name.includes(q)) return 3
            if (e.genericName.toLowerCase().includes(q) || e.keywords.some(k => k.toLowerCase().startsWith(q))) return 2
            let i = 0; for (const c of name) if (c === q[i]) i++
            return i === q.length && q.length > 2 ? 1 : 0
        }
        const all = DesktopEntries.applications.values.filter(e => !e.noDisplay).map(e => ({ e, s: score(e), n: root.used[e.id] ?? 0 }))
        const least = q && all.some(r => r.s > 2) ? 3 : 1      // loose matches only when no name fits
        return all.filter(r => r.s >= least)
            .sort((a, b) => b.s - a.s || b.n - a.n || a.e.name.localeCompare(b.e.name)).map(r => r.e)
    }
    function open(entry) {
        if (!entry) { if (sum) Quickshell.clipboardText = sum; Shell.close(); return }
        const now = Object.assign({}, used); now[entry.id] = (now[entry.id] ?? 0) + 1; used = now; memory.setText(JSON.stringify(now))
        Shell.close()
        Shell.start(entry.runInTerminal ? ["kitty", ...entry.command] : [...entry.command], entry.workingDirectory)
    }

    Rectangle {
        id: field
        x: 18; y: 18; width: parent.width - 36; height: 46; radius: 23; color: Theme.faint
        border.width: 1; border.color: Qt.alpha(Theme.a1, .55)
        Sym { id: glass; x: 16; height: parent.height; name: root.sum ? "calculator" : "search"; color: Theme.a2 }
        TextInput {
            id: search
            anchors { left: glass.right; leftMargin: 12; right: result.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            focus: true
            color: Theme.ink; font.family: Theme.font; font.pixelSize: 17; font.weight: 500
            selectionColor: Theme.a1; selectedTextColor: "#0a0c12"; clip: true
            cursorDelegate: Rectangle { width: 2; radius: 1; color: Theme.a2; SequentialAnimation on opacity { running: search.activeFocus; loops: Animation.Infinite; PauseAnimation { duration: 500 } NumberAnimation { to: 0; duration: 80 } PauseAnimation { duration: 400 } NumberAnimation { to: 1; duration: 80 } } }
            Keys.onPressed: event => {
                const step = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -6, [Qt.Key_Down]: 6, [Qt.Key_Tab]: 1, [Qt.Key_Backtab]: -1 }[event.key]
                if (event.key === Qt.Key_Escape) Shell.close()
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.open(root.sum ? null : root.found[grid.currentIndex] ?? null)
                else if (step && root.found.length) grid.currentIndex = Math.max(0, Math.min(root.found.length - 1, grid.currentIndex + step))
                else return
                event.accepted = true
            }
            Label { anchors.verticalCenter: parent.verticalCenter; visible: search.text === ""; text: "Search apps or type a sum"; font.pixelSize: 17; color: Theme.muted }
        }
        Label { id: result; anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } text: root.sum ? "= " + root.sum : ""; width: root.sum ? implicitWidth : 0; font.pixelSize: 19; font.weight: 600; color: Theme.a2 }
    }
    GridView {
        id: grid
        anchors { top: field.bottom; topMargin: 12; left: parent.left; leftMargin: 18; right: parent.right; rightMargin: 14; bottom: parent.bottom; bottomMargin: 14 }
        cellWidth: 101; cellHeight: 90
        clip: true
        model: ScriptModel { values: root.found }
        highlightMoveDuration: 130
        highlight: Rectangle { radius: 20; color: Theme.hover; border.width: 1; border.color: Qt.alpha(Theme.a2, .5) }
        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            width: grid.cellWidth; height: grid.cellHeight
            IconImage { id: pic; anchors.horizontalCenter: parent.horizontalCenter; y: 13; implicitSize: 40; source: Quickshell.iconPath(cell.modelData.icon, "application-x-executable")
                scale: cellArea.pressed ? .86 : grid.currentIndex === cell.index ? 1.1 : 1
                Behavior on scale { SpringAnimation { spring: 6; damping: .28 } } }
            Label { anchors { top: pic.bottom; topMargin: 8; left: parent.left; right: parent.right; margins: 6 } horizontalAlignment: Text.AlignHCenter; text: cell.modelData.name; font.pixelSize: 12 }
            MouseArea { id: cellArea; anchors.fill: parent; hoverEnabled: true; onPositionChanged: grid.currentIndex = cell.index; onClicked: root.open(cell.modelData) }
        }
        Label { anchors.centerIn: parent; visible: root.found.length === 0 && !root.sum; text: "No app with that name"; color: Theme.muted }
        Label { anchors.centerIn: parent; visible: root.sum !== ""; text: "Enter copies the result"; color: Theme.muted }
    }
}
