import QtQuick

// Burns "source" away in "duration" ms (burn.frag, compiled with: qsb --glsl "100 es,120,150" -o burn.frag.qsb burn.frag)
ShaderEffect {
    id: burn
    property var source
    property bool running: false
    property int duration: 1250
    property real t: 0
    readonly property real aspect: width / Math.max(1, height)
    readonly property real seed: 1 + Math.random() * 40
    signal finished()
    fragmentShader: Qt.resolvedUrl("burn.frag.qsb")
    blending: true
    visible: t < 1
    NumberAnimation on t { running: burn.running; from: .1; to: 1; duration: burn.duration; easing.type: Easing.Linear; onFinished: burn.finished() }
}
