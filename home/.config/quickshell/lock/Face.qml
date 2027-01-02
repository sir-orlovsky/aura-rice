import QtQuick
import QtQuick.Effects
import Quickshell

Item {
    id: face
    required property var lock
    property string screenName
    property bool still: false        // only a picture of the lock screen, for the way out
    readonly property color ink: "#f4f6fb"
    readonly property color soft: Qt.alpha(ink, .62)
    component T: Text { color: face.soft; font.family: "Oxanium"; font.weight: 500; font.pixelSize: 17 }

    Item { id: back; anchors.fill: parent; clip: true
        Rectangle { anchors.fill: parent; color: "#05060b" }
        Image { id: wall; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: false; visible: false
            sourceSize.width: Math.ceil(face.width / 2) || 640
            source: "file://" + Quickshell.env("HOME") + "/.config/hypr/wallpaper_effects/.wallpaper_current" }
        MultiEffect { anchors.fill: parent; anchors.margins: -24; source: wall; blurEnabled: true; blur: .55; blurMax: 24; autoPaddingEnabled: false }
    }

    Item { id: content; anchors.fill: parent
        Row { id: time; visible: false; anchors.horizontalCenter: parent.horizontalCenter; y: face.height * .5 - 275
            T { text: Qt.formatDateTime(face.lock.now, "HH"); color: face.ink; font.pixelSize: 157; font.variableAxes: ({ wght: 650 }) }
            T { text: ":" + Qt.formatDateTime(face.lock.now, "mm"); color: Qt.alpha(face.ink, .72); font.pixelSize: 157; font.variableAxes: ({ wght: 300 }) }
        }
        MultiEffect { source: time; anchors.fill: time; shadowEnabled: true; shadowColor: face.lock.a1; shadowBlur: 1; blurMax: 48; shadowOpacity: .6 }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: face.height * .5 - 106; font.pixelSize: 25; text: face.lock.now.toLocaleDateString(Qt.locale("en_US"), "dddd, d MMMM") }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: face.height * .5 - 46; font.pixelSize: 19; color: Qt.alpha(face.ink, .8); text: Quickshell.env("USER") }

        // the password field
        Item { id: field; width: 304; height: 54; x: (face.width - width) / 2 + shake; y: face.height * .5 - 7
            property real shake: 0
            property color edge1: face.lock.note ? "#ff6b7a" : face.lock.caps ? "#ffb454" : face.lock.a1
            property color edge2: face.lock.note ? "#ff6b7a" : face.lock.caps ? "#ffb454" : face.lock.a2
            Behavior on edge1 { ColorAnimation { duration: 180 } }
            Behavior on edge2 { ColorAnimation { duration: 180 } }
            SequentialAnimation { id: shaking; loops: 3
                NumberAnimation { target: field; property: "shake"; to: 9; duration: 45 }
                NumberAnimation { target: field; property: "shake"; to: -9; duration: 60 }
                NumberAnimation { target: field; property: "shake"; to: 0; duration: 45 } }
            Connections { target: face.lock; enabled: !face.still; function onWrong() { shaking.restart() } }
            RectangularShadow { anchors.fill: parent; radius: 27; blur: 44; color: Qt.alpha(field.edge1, .5) }
            Rectangle { anchors.fill: parent; radius: 27
                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: field.edge1 } GradientStop { position: 1; color: field.edge2 } } }
            Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 25; color: "#0b0d13" }
            Text { anchors.centerIn: parent; visible: face.lock.typed === ""; font.family: "Oxanium"; font.pixelSize: 16; font.weight: 500
                color: face.lock.note ? "#ff8e99" : Qt.alpha(face.ink, .5)
                text: face.lock.checking ? "Checking" : face.lock.looking ? "Looking for you" : face.lock.note || (face.lock.caps ? "Caps Lock is on" : "Password") }
            Row { anchors.centerIn: parent; spacing: 7
                Repeater { model: Math.min(face.lock.typed.length, 18)
                    Rectangle { width: 9; height: 9; radius: 5; color: face.ink; opacity: face.lock.checking ? .45 : 1
                        NumberAnimation on scale { running: !face.still; from: .2; to: 1; duration: 190; easing.type: Easing.OutBack } } } }
        }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: face.height * .5 + 62; font.pixelSize: 16; text: face.lock.layout
            MouseArea { anchors.fill: parent; anchors.margins: -10; enabled: !face.still; cursorShape: Qt.PointingHandCursor; onClicked: face.lock.switchLayout() } }

        // weather
        Row { x: 28; anchors.bottom: parent.bottom; anchors.bottomMargin: 24; spacing: 16; visible: face.lock.weather[1] !== ""
            Text { anchors.verticalCenter: parent.verticalCenter; text: face.lock.weather[0]; color: face.ink; font.family: "JetBrainsMono Nerd Font Propo"; font.pixelSize: 40 }
            Column { spacing: 3
                T { text: face.lock.weather[1]; font.pixelSize: 25; color: Qt.alpha(face.ink, .92) }
                T { text: face.lock.weather[2]; font.pixelSize: 16 } }
        }
        Column { anchors.right: parent.right; anchors.rightMargin: 28; anchors.bottom: parent.bottom; anchors.bottomMargin: 24; spacing: 5
            Repeater { model: face.lock.power.filter(l => l)
                T { required property string modelData; anchors.right: parent.right; font.pixelSize: 16; text: modelData } } }
    }

    // typing works from the first moment, also while the desktop still burns
    TextInput { id: input; opacity: 0; width: 1; height: 1; focus: !face.still; enabled: !face.still; readOnly: face.lock.checking || face.lock.leaving
        echoMode: TextInput.NoEcho; inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText; maximumLength: 512
        onTextEdited: { face.lock.typed = text; if (text) face.lock.note = "" }
        Connections { target: face.lock; function onTypedChanged() { if (input.text !== face.lock.typed) input.text = face.lock.typed } }
        Keys.onPressed: event => {
            face.lock.touch(true)
            if (event.isAutoRepeat && event.key !== Qt.Key_Backspace) { event.accepted = true; return }      // a key held down or lain on counts once
            if (event.key === Qt.Key_Space && (event.modifiers & Qt.AltModifier)) { face.lock.switchLayout(); event.accepted = true; return }      // as on the desktop
            if (event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter) face.lock.look(false)
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { face.lock.submit(); event.accepted = true }
            else if (event.key === Qt.Key_Escape) { face.lock.typed = ""; event.accepted = true }
            else if (event.text.length === 1 && event.text.toLowerCase() !== event.text.toUpperCase())
                face.lock.caps = (event.text === event.text.toUpperCase()) !== !!(event.modifiers & Qt.ShiftModifier)
        }
        Keys.onReleased: event => { if (event.key === Qt.Key_CapsLock) face.lock.caps = false; face.lock.readLayout() }
    }
    MouseArea { anchors.fill: parent; z: -1; enabled: !face.still; hoverEnabled: true; onPressed: input.forceActiveFocus(); onPositionChanged: { face.lock.touch(false); face.lock.look(false) } }
    HoverHandler { enabled: !face.still; cursorShape: Qt.ArrowCursor }

    // the desktop as it looked a moment ago, burning away
    Loader { anchors.fill: parent; active: !face.still && face.lock.burn && face.screenName !== ""
        sourceComponent: Item {
            Image { id: shot; anchors.fill: parent; asynchronous: false; cache: false; visible: false; source: "file://" + face.lock.run + "/" + face.screenName + ".ppm" }
            Burn { anchors.fill: parent; source: shot; visible: shot.status === Image.Ready && t < 1; running: shot.status === Image.Ready; onFinished: shot.source = "" }
        }
    }
}
