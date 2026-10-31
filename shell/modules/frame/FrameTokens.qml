pragma Singleton

import QtQuick
import qs.components
import qs.modules.bar
import qs.services

QtObject {
    id: root

    readonly property int width: Config.values.frame?.enabled ? Appearance.scaled(Config.values.frame.width) : 0

    // No thicker than the bar, so the bar's edge stays the bar's.
    function _problems(values) {
        const width = values.frame?.width;
        return width >= 0 && Appearance.scaled(width) <= BarTokens.thickness ? [] : [`[frame] width ${width} is not from 0 to the bar's thickness`];
    }

    Component.onCompleted: Config.addCheck(root._problems)
}
