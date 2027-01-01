import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import "symbols.js" as Symbols

// Login screen of the Aura desktop: the time, who you are, one field. Everything else stays small in the corners.
Rectangle {
    id: root
    width: 1280; height: 800
    color: "#05060b"
    readonly property real u: height / 960     // as big as the lock screen at 125 %
    readonly property color a1: config.first || "#8f7bff"
    readonly property color a2: config.second || "#3fd0ff"
    readonly property color ink: "#f4f6fb"
    readonly property color muted: Qt.rgba(.95, .96, 1, .6)
    property int who: Math.max(0, userModel.lastIndex)
    property int session: Math.max(0, sessionModel.lastIndex)
    property bool busy: false
    property string problem: ""
    FontLoader { id: face; source: "Oxanium.ttf" }
    FontLoader { id: symbols; source: "DesktopSymbols-Regular.ttf" }

    function login() {
        if (busy || password.text === "") return
        problem = ""; busy = true
        sddm.login(users.count ? users.itemAt(who).login : "", password.text, session)
    }
    Connections {
        target: sddm
        function onLoginSucceeded() { leave.start() }
        function onLoginFailed() { root.busy = false; root.problem = "Wrong password"; password.text = ""; shake.restart(); password.forceActiveFocus() }
    }

    component Words: Text { color: root.ink; font.family: face.name; font.pixelSize: 15 * root.u; font.weight: 500 }
    component Symbol: Text { property string name; text: Symbols.get(name); color: root.ink; font.family: symbols.name; font.pixelSize: 20 * root.u }
    component Pill: Rectangle {
        property alias text: words.text
        property bool on: false
        signal chosen()
        width: words.implicitWidth + 26 * root.u; height: 32 * root.u; radius: height / 2
        color: on ? Qt.alpha(root.a1, .28) : pill.containsMouse || activeFocus ? Qt.rgba(1, 1, 1, .14) : Qt.rgba(1, 1, 1, .06)
        border.width: 1; border.color: on ? Qt.alpha(root.a1, .7) : "transparent"
        activeFocusOnTab: true
        Keys.onReturnPressed: chosen(); Keys.onSpacePressed: chosen()
        Words { id: words; anchors.centerIn: parent; font.pixelSize: 13 * root.u }
        MouseArea { id: pill; anchors.fill: parent; hoverEnabled: true; onClicked: parent.chosen() }
    }

    Image { id: sky; anchors.fill: parent; source: config.background || "background.jpg"; fillMode: Image.PreserveAspectCrop; smooth: true }

    // The start-up animation ends with this logo in this place. It leaves while the login comes in.
    Item {
        anchors.fill: parent
        readonly property real u: height / 1200
        NumberAnimation on opacity { from: 1; to: 0; duration: 480; easing.type: Easing.InOutQuad }
        transform: Translate { NumberAnimation on y { from: 0; to: -46 * root.u; duration: 520; easing.type: Easing.InQuad } }
        Image { source: "glow.png"; width: 700 * parent.u; height: width; x: (parent.width - width) / 2; y: parent.height * .42 - height / 2; opacity: .72; smooth: true }
        Image { source: "logo.png"; width: 160 * parent.u; height: width; x: (parent.width - width) / 2; y: parent.height * .42 - height / 2; smooth: true; mipmap: true }
    }

    Item {
        id: stage
        anchors.fill: parent
        opacity: 0
        SequentialAnimation on opacity { PauseAnimation { duration: 180 } NumberAnimation { from: 0; to: 1; duration: 420; easing.type: Easing.OutCubic } }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 150 * root.u + rise
            property real rise: 24 * root.u
            NumberAnimation on rise { to: 0; duration: 750; easing.type: Easing.OutCubic }
            spacing: 2 * root.u
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                Words { id: hh; font.pixelSize: 124 * root.u; font.weight: 600; font.features: ({ tnum: 1 }) }
                Words { text: ":"; font.pixelSize: 108 * root.u; font.weight: 300; color: root.a1 }
                Words { id: mm; font.pixelSize: 124 * root.u; font.weight: 300; font.features: ({ tnum: 1 }) }
            }
            Words { id: day; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 20 * root.u; color: root.muted }
            Timer { interval: 1000; repeat: true; running: true; triggeredOnStart: true; onTriggered: { const n = new Date(); hh.text = Qt.formatTime(n, "HH"); mm.text = Qt.formatTime(n, "mm"); day.text = Qt.locale("en_GB").toString(n, "dddd, d MMMM") } }
        }

        Column {
            id: middle
            anchors.horizontalCenter: parent.horizontalCenter
            y: 408 * root.u
            spacing: 14 * root.u
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8 * root.u
                Repeater {
                    id: users
                    model: userModel
                    Pill {
                        required property int index
                        required property string name
                        required property string realName
                        readonly property string login: name
                        text: realName || name
                        on: users.count > 1 && index === root.who
                        onChosen: { root.who = index; password.forceActiveFocus() }
                    }
                }
            }
            Item {
                id: field
                property real push: 0
                width: 320 * root.u; height: 52 * root.u
                transform: Translate { x: field.push }
                SequentialAnimation { id: shake; loops: 1
                    NumberAnimation { target: field; property: "push"; to: -14 * root.u; duration: 50 } NumberAnimation { target: field; property: "push"; to: 12 * root.u; duration: 70 }
                    NumberAnimation { target: field; property: "push"; to: -8 * root.u; duration: 70 } NumberAnimation { target: field; property: "push"; to: 0; duration: 90; easing.type: Easing.OutCubic } }
                RectangularShadow { anchors.fill: parent; radius: height / 2; blur: 46 * root.u; offset: Qt.vector2d(-8, 2); color: Qt.alpha(root.problem ? "#ff6b7a" : root.a1, root.busy ? .75 : .42); Behavior on color { ColorAnimation { duration: 250 } } }
                RectangularShadow { anchors.fill: parent; radius: height / 2; blur: 46 * root.u; offset: Qt.vector2d(10, 3); color: Qt.alpha(root.problem ? "#ff6b7a" : root.a2, root.busy ? .6 : .28); Behavior on color { ColorAnimation { duration: 250 } } }
                Rectangle { anchors.fill: parent; radius: height / 2; color: Qt.rgba(.035, .04, .055, .86) }
                Shape {
                    id: ring
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    property real turn: 35
                    NumberAnimation on turn { running: root.busy; from: 395; to: 35; duration: 1100; loops: Animation.Infinite }
                    ShapePath {
                        strokeWidth: -1; fillRule: ShapePath.OddEvenFill
                        fillGradient: ConicalGradient { centerX: ring.width / 2; centerY: ring.height / 2; angle: ring.turn
                            GradientStop { position: 0; color: root.problem ? "#ff6b7a" : root.a2 } GradientStop { position: .5; color: root.problem ? "#ff6b7a" : root.a1 } GradientStop { position: 1; color: root.problem ? "#ff6b7a" : root.a2 } }
                        PathRectangle { width: ring.width; height: ring.height; radius: height / 2 }
                        PathRectangle { x: 2; y: 2; width: ring.width - 4; height: ring.height - 4; radius: height / 2 }
                    }
                }
                TextInput {
                    id: password
                    anchors { left: parent.left; leftMargin: 24 * root.u; right: go.left; rightMargin: 8 * root.u; verticalCenter: parent.verticalCenter }
                    focus: true
                    enabled: !root.busy
                    echoMode: TextInput.Password; passwordCharacter: "●"; passwordMaskDelay: 0
                    color: root.ink; font.family: face.name; font.pixelSize: 16 * root.u; font.letterSpacing: 3
                    selectionColor: root.a1; clip: true
                    onAccepted: root.login()
                    onTextEdited: root.problem = ""
                    Keys.onPressed: event => { if (event.key === Qt.Key_Space && (event.modifiers & Qt.AltModifier)) { root.nextLayout(); event.accepted = true } }
                    Words { visible: password.text === ""; anchors.verticalCenter: parent.verticalCenter; text: root.busy ? "One moment" : "Password"; color: root.muted }
                }
                Rectangle {
                    id: go
                    anchors { right: parent.right; rightMargin: 7 * root.u; verticalCenter: parent.verticalCenter }
                    width: 38 * root.u; height: width; radius: width / 2
                    opacity: password.text === "" ? .35 : 1
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: root.a1 } GradientStop { position: 1; color: root.a2 } }
                    Symbol { anchors.centerIn: parent; name: "arrow_right"; color: "#0a0c12" }
                    MouseArea { anchors.fill: parent; onClicked: root.login() }
                }
            }
            Words {
                anchors.horizontalCenter: parent.horizontalCenter
                font.pixelSize: 13 * root.u
                text: root.problem || (keyboard.capsLock ? "Caps Lock is on" : " ")
                color: root.problem ? "#ff8b97" : "#ffb454"
            }
        }

        Row {       // what to start
            anchors { left: parent.left; bottom: parent.bottom; margins: 26 * root.u }
            spacing: 8 * root.u
            Repeater {
                model: sessionModel
                Pill { required property int index; required property string name; text: name; on: index === root.session; onChosen: { root.session = index; password.forceActiveFocus() } }
            }
        }
        Row {
            anchors { right: parent.right; bottom: parent.bottom; margins: 26 * root.u }
            spacing: 8 * root.u
            Pill {
                readonly property var all: keyboard.layouts
                visible: all.length > 0
                text: all.length ? all[keyboard.currentLayout].longName + (all.length > 1 ? "  ·  Alt+Space" : "") : ""
                onChosen: { root.nextLayout(); password.forceActiveFocus() }
            }
            Repeater {
                model: [["sleep", sddm.canSuspend, "suspend"], ["arrow_counterclockwise", sddm.canReboot, "reboot"], ["power", sddm.canPowerOff, "powerOff"]]
                Pill {
                    required property var modelData
                    visible: modelData[1]
                    width: height; text: ""
                    onChosen: sddm[modelData[2]]()
                    Symbol { anchors.centerIn: parent; name: parent.modelData[0]; font.pixelSize: 17 * root.u }
                }
            }
        }
    }
    NumberAnimation { id: leave; target: stage; property: "opacity"; to: 0; duration: 260 }
    function nextLayout() { const n = keyboard.layouts.length; if (n > 1) keyboard.currentLayout = (keyboard.currentLayout + 1) % n }
    Component.onCompleted: password.forceActiveFocus()
}
