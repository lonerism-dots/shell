import QtQuick
import qs.components

// A filled box with the compositor's corner curve: each corner is a
// superellipse of `radius` and the exponent `power`, drawn by
// assets/shaders/box.frag.
ShaderEffect {
    id: root

    property color color
    property real radius: Appearance.corner.element
    property real power: Appearance.corner.power

    readonly property vector2d size: Qt.vector2d(root.width, root.height)
    // A corner rounded to half the shorter side is a half circle, so a box that
    // narrow ends round instead of square.
    readonly property real exponent: root.radius >= Math.min(root.width, root.height) / 2 ? 2 : root.power

    fragmentShader: Qt.resolvedUrl("../assets/shaders/box.frag.qsb")
}
