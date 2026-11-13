import QtQuick
import qs.components.motion
import qs.modules.core
import qs.modules.core.surface.panel

Item {
    id: root

    required property string screenName

    readonly property SurfaceController controller: SurfaceController {
        screenName: root.screenName
    }
    // The thickest panel on each edge: top, right, bottom, left.
    readonly property vector4d insets: root._thickest(ui.panels)
    // From 0 to 1; a fullscreen window takes the panels off the screen.
    readonly property real shown: Math.max(0, Math.min(1, showing.value))
    // The insets as drawn now. The exclusive zones keep `insets`, so the
    // windows do not move on every frame.
    readonly property vector4d drawnInsets: root.insets.times(root.shown)
    // Where the windows sit, inside the insets.
    readonly property rect opening: Qt.rect(root.insets.w, root.insets.x, root.width - root.insets.w - root.insets.y, root.height - root.insets.x - root.insets.z)
    readonly property color color: CoreTokens.color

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

    // 1 for each edge the part stands on: top, right, bottom, left.
    function edgesOf(edge) {
        if (edge === Panel.All)
            return Qt.vector4d(1, 1, 1, 1);
        const side = CoreTokens.side;
        return Qt.vector4d(side === Qt.TopEdge ? 1 : 0, side === Qt.RightEdge ? 1 : 0, side === Qt.BottomEdge ? 1 : 0, side === Qt.LeftEdge ? 1 : 0);
    }

    function placeOf(edge, thickness) {
        if (edge === Panel.All)
            return Qt.rect(0, 0, root.width, root.height);
        const side = CoreTokens.side;
        const vertical = CoreTokens.axis === Qt.Vertical;
        return Qt.rect(side === Qt.RightEdge ? root.width - thickness : 0, side === Qt.BottomEdge ? root.height - thickness : 0, vertical ? thickness : root.width, vertical ? root.height : thickness);
    }

    // The insets at the start and the end of `edge`, along CoreTokens.axis.
    function endsOf(edge) {
        if (edge === Panel.All)
            return Qt.vector2d(0, 0);
        return CoreTokens.axis === Qt.Vertical ? Qt.vector2d(root.insets.x, root.insets.z) : Qt.vector2d(root.insets.w, root.insets.y);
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

        to: root.controller.fullscreen ? 0 : 1
    }

    // Drawn by assets/shaders/surface.frag.
    ShaderEffect {
        readonly property vector2d size: Qt.vector2d(width, height)
        readonly property vector4d edges: root.drawnInsets
        readonly property real radius: CoreTokens.radius * root.shown
        readonly property real power: CoreTokens.power
        readonly property vector4d gaps: CoreTokens.gaps.times(root.shown)
        readonly property color color: root.color
        readonly property real panelCorners: CoreTokens.panelCorners ? 1 : 0

        anchors.fill: parent
        fragmentShader: Qt.resolvedUrl("../../../assets/shaders/surface.frag.qsb")
    }

    Ui {
        id: ui

        anchors.fill: parent
        surface: root
    }
}
