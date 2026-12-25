import QtQuick
import QtQuick.Shapes

Shape {
    id: root
    property color color: Theme.a2
    width: 16; height: 16
    preferredRendererType: Shape.CurveRenderer
    ShapePath { strokeColor: root.color; strokeWidth: 2.4; fillColor: "transparent"; capStyle: ShapePath.RoundCap
        PathAngleArc { centerX: 8; centerY: 8; radiusX: 6.5; radiusY: 6.5; startAngle: 0; sweepAngle: 250 } }
    RotationAnimator on rotation { running: root.visible; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
}
