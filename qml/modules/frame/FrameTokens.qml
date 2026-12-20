pragma Singleton

import QtQuick
import qs.components
import qs.modules.bar
import qs.services

QtObject {
    id: root

    readonly property bool _enabled: Config.value("frame.enabled") ?? false
    // No thicker than the bar, so the bar's edge stays the bar's.
    readonly property real _width: Config.value("frame.width", {
        whole: true,
        min: 1,
        check: width => Appearance.scaled(width) <= BarTokens.thickness,
        allowed: "whole numbers from 1 to the bar's thickness"
    }) ?? 0
    readonly property int width: root._enabled ? Appearance.scaled(root._width) : 0
}
