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

    function _gap(told) {
        return told >= 0 ? told : root.assumedGap;
    }
}
