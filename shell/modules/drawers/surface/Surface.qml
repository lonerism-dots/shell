import QtQuick
import qs.services

// The shape of the surface, drawn by assets/shaders/surface.frag. Its corners
// take their reach and curve from the compositor's window corners and gaps.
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
    // How much shorter along the strip a corner is than one concentric with
    // the window corner under it.
    readonly property int cornerTrim: 2

    readonly property real _radius: Compositor.windowRadius >= 0 ? Compositor.windowRadius : root.assumedRadius

    readonly property vector2d size: Qt.vector2d(root.width, root.height)
    readonly property real power: Compositor.windowRoundingPower >= 0 ? Compositor.windowRoundingPower : root.assumedRoundingPower
    readonly property real gap: root._gap(Compositor.outerGapTop)
    readonly property vector2d reach: Qt.vector2d(root._reach(Compositor.outerGapLeft), root._reach(Compositor.outerGapRight))
    readonly property color color: Qt.alpha(Theme.surface, Config.values.surface?.opacity ?? 1)

    function _reach(sideGap) {
        return Math.max(0, root._gap(sideGap) + root._radius - root.cornerTrim);
    }

    function _gap(told) {
        return told >= 0 ? told : root.assumedGap;
    }

    fragmentShader: Qt.resolvedUrl("../../../assets/shaders/surface.frag.qsb")
}
