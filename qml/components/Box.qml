import QtQuick
import qs.components

// Each corner is a superellipse of `radius` and `power`, drawn by
// assets/shaders/box.frag.
ShaderEffect {
    id: root

    property color color
    property real radius: Appearance.corner.element
    property real power: Appearance.corner.power

    readonly property vector2d size: Qt.vector2d(root.width, root.height)
    readonly property real exponent: {
        const limit = Math.min(root.width, root.height) / 2;
        if (!Appearance.corner.automatic)
            return root.radius >= limit ? 2 : root.power;
        if (limit <= 0 || root.radius <= limit || root.power <= 2)
            return root.power;

        // Preserve the diagonal cut of the corner up to the circular limit.
        const depth = root.radius * (1 - Math.pow(0.5, 1 / root.power));
        const maximumDepth = limit * (1 - 1 / Math.SQRT2);
        if (depth >= maximumDepth)
            return 2;
        return Math.max(2, Math.min(root.power, -Math.LN2 / Math.log(1 - depth / limit)));
    }

    fragmentShader: Qt.resolvedUrl("../assets/shaders/box.frag.qsb")
}
