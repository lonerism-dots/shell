import QtQuick
import qs.services

// The shape of the surface, drawn by assets/shaders/surface.frag. Its corners
// follow the compositor's window corners and gaps.
ShaderEffect {
    id: root

    // Every uniform is a real: an int property reaches the shader as an int,
    // which the float uniforms do not read.
    required property real stripHeight

    // The window corner and gap assumed while the compositor does not tell
    // its own.
    readonly property int assumedRadius: 20
    readonly property real assumedRoundingPower: 2
    readonly property int assumedGap: 8

    readonly property vector2d size: Qt.vector2d(root.width, root.height)
    readonly property real radius: Compositor.windowRadius >= 0 ? Compositor.windowRadius : root.assumedRadius
    readonly property real power: Compositor.windowRoundingPower >= 0 ? Compositor.windowRoundingPower : root.assumedRoundingPower
    readonly property vector4d gaps: Qt.vector4d(root._gap(Compositor.outerGapTop), root._gap(Compositor.outerGapRight), root._gap(Compositor.outerGapBottom), root._gap(Compositor.outerGapLeft))
    readonly property color color: Qt.alpha(Theme.surface, Config.values.surface?.opacity ?? 1)


    function _gap(told) {
        return told >= 0 ? told : root.assumedGap;
    }

    fragmentShader: Qt.resolvedUrl("../../../assets/shaders/surface.frag.qsb")
}
