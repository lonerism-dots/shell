import QtQuick
import qs.services

// The shape of the surface, drawn by assets/shaders/surface.frag. The corners
// of its opening take their curve from the compositor's window corners and
// gaps.
ShaderEffect {
    id: root

    // How far the surface reaches in from each edge: top, right, bottom,
    // left.
    required property vector4d edges

    // The window corner and gap assumed while the compositor does not tell
    // its own.
    readonly property int assumedRadius: 20
    readonly property real assumedRoundingPower: 2
    readonly property int assumedGap: 8

    readonly property vector2d size: Qt.vector2d(root.width, root.height)
    readonly property var _frame: Config.values.corners?.frame
    readonly property var _framePower: Config.values.corners?.framePower
    // The curve the opening keeps the gap from: the windows' corner, or for a
    // `[corners] frame` radius the curve that leaves the opening that radius.
    readonly property real radius: typeof root._frame === "number" ? Math.max(0, root._frame - Math.min(root.gaps.x, root.gaps.y, root.gaps.z, root.gaps.w)) : Compositor.windowRadius >= 0 ? Compositor.windowRadius : root.assumedRadius
    readonly property real power: typeof root._framePower === "number" ? root._framePower : Compositor.windowRoundingPower >= 0 ? Compositor.windowRoundingPower : root.assumedRoundingPower
    readonly property vector4d gaps: Qt.vector4d(root._gap(Compositor.outerGapTop), root._gap(Compositor.outerGapRight), root._gap(Compositor.outerGapBottom), root._gap(Compositor.outerGapLeft))
    readonly property var _opacity: Config.values.surface?.opacity
    readonly property color color: typeof root._opacity === "number" ? Qt.alpha(Theme.surface, root._opacity) : Theme.surface

    function _gap(told) {
        return told >= 0 ? told : root.assumedGap;
    }

    fragmentShader: Qt.resolvedUrl("../../../assets/shaders/surface.frag.qsb")
}
