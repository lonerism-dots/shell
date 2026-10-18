import QtQuick
import qs.components

// A filled box with the compositor's corner curve: each corner is a
// superellipse of `radius` and the exponent `power`, drawn by
// assets/shaders/box.frag.
ShaderEffect {
    id: root

    property color color
    property real radius: Appearance.corner.panel
    property real power: Appearance.corner.power

    readonly property vector2d size: Qt.vector2d(root.width, root.height)

    fragmentShader: Qt.resolvedUrl("../assets/shaders/box.frag.qsb")
}
