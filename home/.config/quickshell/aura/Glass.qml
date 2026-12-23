import QtQuick
import QtQuick.Shapes
import QtQuick.Effects

// A pane of dark glass with an aura: a glow behind it and a light that runs around the edge while `live`.
Item {
    id: root
    property real radius: 19
    property real glow: .14            // resting strength of the glow
    property bool live: false
    property bool endless: false       // keep running while something is in progress
    property color tone: Theme.a1
    property color tone2: Theme.a2
    property real heat: live ? 1 : 0
    Behavior on heat { NumberAnimation { duration: root.live ? 160 : 700; easing.type: Easing.OutCubic } }

    RectangularShadow {
        anchors.fill: parent
        radius: root.radius
        blur: 26 + 20 * root.heat
        spread: 1 + 2 * root.heat
        color: Qt.alpha(root.tone, root.glow + .42 * root.heat)
        offset: Qt.vector2d(-8 * root.heat, 2)
    }
    RectangularShadow {
        visible: root.heat > .01
        anchors.fill: parent
        radius: root.radius
        blur: 40
        color: Qt.alpha(root.tone2, .38 * root.heat)
        offset: Qt.vector2d(10, 3)
    }
    Rectangle { anchors.fill: parent; radius: root.radius; color: Theme.glass; border.width: 1; border.color: Theme.line }

    Shape {
        id: ring
        anchors.fill: parent
        visible: root.heat > .01
        opacity: root.heat
        preferredRendererType: Shape.CurveRenderer
        property real turn: 0
        ShapePath {
            strokeWidth: -1
            fillRule: ShapePath.OddEvenFill
            fillGradient: ConicalGradient {
                centerX: ring.width / 2; centerY: ring.height / 2; angle: ring.turn
                GradientStop { position: 0; color: root.tone }
                GradientStop { position: .22; color: Qt.alpha(root.tone, 0) }
                GradientStop { position: .42; color: Qt.alpha(root.tone2, 0) }
                GradientStop { position: .55; color: root.tone2 }
                GradientStop { position: .74; color: Qt.alpha(root.tone2, 0) }
                GradientStop { position: .84; color: Qt.alpha(root.tone, 0) }
                GradientStop { position: 1; color: root.tone }
            }
            PathRectangle { width: ring.width; height: ring.height; radius: root.radius }
            PathRectangle { x: 1.6; y: 1.6; width: Math.max(1, ring.width - 3.2); height: Math.max(1, ring.height - 3.2); radius: Math.max(0, root.radius - 1.6) }
        }
        NumberAnimation on turn { running: ring.visible; from: 360; to: 0; duration: root.endless ? 2600 : 1500; loops: Animation.Infinite }
    }
}
