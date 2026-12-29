import QtQuick

ShaderEffect {
    property color ink: "white"
    property real radius: 0
    // How far up the grain reaches, as a share of the height.
    property real reach: 0.4
    // 0 is a level edge; 1 a rolling tide, moved by `time`.
    property real wave: 0
    property real time: 0
    readonly property size resolution: Qt.size(width, height)

    fragmentShader: Qt.resolvedUrl("shaders/grain.frag.qsb")
}
