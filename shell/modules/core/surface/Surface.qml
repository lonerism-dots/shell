import QtQuick
import qs.components.motion

Item {
    id: root

    required property string screenName

    readonly property SurfaceController controller: controller
    // The thickest panel on each edge: top, right, bottom, left.
    readonly property vector4d insets: root._thickest(zone.panels)
    // From 0 to 1; a fullscreen window takes the panels off the screen.
    readonly property real shown: Math.max(0, Math.min(1, showing.value))
    // The insets as drawn now. The exclusive zones keep `insets`, so the
    // windows do not move on every frame.
    readonly property vector4d drawnInsets: root.insets.times(root.shown)
    // Where the windows sit, inside the insets.
    readonly property rect opening: Qt.rect(root.insets.w, root.insets.x, root.width - root.insets.w - root.insets.y, root.height - root.insets.x - root.insets.z)
    readonly property color color: SurfaceTokens.color

    // `edge` is a Qt.Edge.
    function inset(edge) {
        switch (edge) {
        case Qt.TopEdge:
            return root.insets.x;
        case Qt.RightEdge:
            return root.insets.y;
        case Qt.BottomEdge:
            return root.insets.z;
        default:
            return root.insets.w;
        }
    }

    function _thickest(panels) {
        let top = 0;
        let right = 0;
        let bottom = 0;
        let left = 0;
        for (const panel of panels) {
            top = Math.max(top, panel.insets.x);
            right = Math.max(right, panel.insets.y);
            bottom = Math.max(bottom, panel.insets.z);
            left = Math.max(left, panel.insets.w);
        }
        return Qt.vector4d(top, right, bottom, left);
    }

    Animatable {
        id: showing

        to: controller.fullscreen ? 0 : 1
    }

    SurfaceController {
        id: controller

        screenName: root.screenName
    }

    // Drawn by assets/shaders/surface.frag.
    ShaderEffect {
        readonly property vector2d size: Qt.vector2d(width, height)
        readonly property vector4d edges: root.drawnInsets
        readonly property real radius: SurfaceTokens.radius * root.shown
        readonly property real power: SurfaceTokens.power
        readonly property vector4d gaps: SurfaceTokens.gaps.times(root.shown)
        readonly property color color: root.color
        readonly property real panelCorners: SurfaceTokens.panelCorners ? 1 : 0

        anchors.fill: parent
        fragmentShader: Qt.resolvedUrl("../../../assets/shaders/surface.frag.qsb")
    }

    SurfaceZone {
        id: zone

        anchors.fill: parent
        surface: root
    }
}
