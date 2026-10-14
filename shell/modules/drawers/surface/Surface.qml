import QtQuick
import qs.services

// The shape of the surface, drawn by assets/shaders/surface.frag. The corners
// of its opening take their curve from the compositor's window corners and
// gaps.
ShaderEffect {
    id: root

    // Every uniform is a real: an int property reaches the shader as an int,
    // which the float uniforms do not read.
    required property real stripHeight
    required property real frame

    // The window corner and gap assumed while the compositor does not tell
    // its own.
    readonly property int assumedRadius: 20
    readonly property real assumedRoundingPower: 2
    readonly property int assumedGap: 8

    readonly property vector2d size: Qt.vector2d(root.width, root.height)
    readonly property real radius: Compositor.windowRadius >= 0 ? Compositor.windowRadius : root.assumedRadius
    readonly property real power: Compositor.windowRoundingPower >= 0 ? Compositor.windowRoundingPower : root.assumedRoundingPower
    readonly property vector4d gaps: Qt.vector4d(root._gap(Compositor.outerGapTop), root._gap(Compositor.outerGapRight), root._gap(Compositor.outerGapBottom), root._gap(Compositor.outerGapLeft))
    readonly property var _opacity: Config.values.surface?.opacity
    readonly property color color: typeof root._opacity === "number" ? Qt.alpha(Theme.surface, root._opacity) : Theme.surface
    // Where the windows begin, from the left edge.
    readonly property real windowsLeft: root.frame + root.gaps.w

    function _gap(told) {
        return told >= 0 ? told : root.assumedGap;
    }

    fragmentShader: Qt.resolvedUrl("../../../assets/shaders/surface.frag.qsb")
}
