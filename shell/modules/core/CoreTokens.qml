pragma Singleton

import QtQuick
import qs.components
import qs.services

QtObject {
    id: root

    // The gaps between the opening and the windows: top, right, bottom, left.
    readonly property vector4d gaps: Qt.vector4d(root._gap(Compositor.outerGapTop), root._gap(Compositor.outerGapRight), root._gap(Compositor.outerGapBottom), root._gap(Compositor.outerGapLeft))
    // The curve the opening keeps the gap from: the windows' corner.
    readonly property real radius: Appearance.corner.windowRadius
    readonly property real power: Appearance.corner.power
    readonly property bool panelCorners: Config.value("surface.panelCorners") ?? false
    readonly property var _opacity: Config.value("surface.opacity", {
        choices: ["theme"],
        min: 0,
        max: 1
    })
    readonly property color color: typeof root._opacity === "number" && Theme.contrast !== "most" ? Qt.alpha(Theme.surface, root._opacity) : Theme.surface

    readonly property var _sides: ({
            top: Qt.TopEdge,
            right: Qt.RightEdge,
            bottom: Qt.BottomEdge,
            left: Qt.LeftEdge
        })
    // The Qt.Edge [surface] orientation names; the bar stands on it.
    readonly property int side: root._sides[Config.value("surface.orientation", {
            choices: Object.keys(root._sides)
        })] ?? Qt.LeftEdge
    // The direction along that side, a Qt.Orientation.
    readonly property int axis: root.side === Qt.LeftEdge || root.side === Qt.RightEdge ? Qt.Vertical : Qt.Horizontal

    // The compositor tells -1 for a gap it does not know.
    function _gap(told) {
        return Math.max(0, told);
    }
}
