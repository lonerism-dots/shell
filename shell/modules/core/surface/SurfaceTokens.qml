pragma Singleton

import QtQuick
import qs.components
import qs.services

QtObject {
    id: root

    readonly property int assumedGap: 8

    // The gaps between the opening and the windows: top, right, bottom, left.
    readonly property vector4d gaps: Qt.vector4d(root._gap(Compositor.outerGapTop), root._gap(Compositor.outerGapRight), root._gap(Compositor.outerGapBottom), root._gap(Compositor.outerGapLeft))
    readonly property var _frame: Config.values.corners?.frame
    readonly property var _framePower: Config.values.corners?.framePower
    // The curve the opening keeps the gap from: the windows' corner, or for a
    // `[corners] frame` radius the curve that leaves the opening that radius.
    readonly property real radius: typeof root._frame === "number" ? Math.max(0, root._frame - Math.min(root.gaps.x, root.gaps.y, root.gaps.z, root.gaps.w)) : Appearance.corner.windowRadius
    readonly property real power: typeof root._framePower === "number" ? root._framePower : Appearance.corner.power
    readonly property var _opacity: Config.values.surface?.opacity
    readonly property color color: typeof root._opacity === "number" ? Qt.alpha(Theme.surface, root._opacity) : Theme.surface

    readonly property var _sides: ({
        top: Qt.TopEdge,
        right: Qt.RightEdge,
        bottom: Qt.BottomEdge,
        left: Qt.LeftEdge
    })
    // The Qt.Edge [layout] orientation names; the bar stands on it.
    readonly property int side: root._sides[Config.values.layout?.orientation] ?? Qt.LeftEdge
    // The direction along that side, a Qt.Orientation.
    readonly property int axis: root.side === Qt.LeftEdge || root.side === Qt.RightEdge ? Qt.Vertical : Qt.Horizontal

    function _gap(told) {
        return told >= 0 ? told : root.assumedGap;
    }

    function _problems(values) {
        const orientation = values.layout?.orientation;
        return root._sides[orientation] ? [] : [`[layout] orientation "${orientation}" is not left, right, top or bottom`];
    }

    Component.onCompleted: Config.addCheck(root._problems)
}
