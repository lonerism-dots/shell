pragma Singleton

import QtQuick
import qs.components
import qs.modules.bar
import qs.services

QtObject {
    id: root

    readonly property int width: Appearance.scaled(Config.values.surface?.frameWidth ?? 0)

    // No thicker than the bar, so the bar's edge stays the bar's.
    function _problems(values) {
        const width = values.surface?.frameWidth;
        return width >= 0 && Appearance.scaled(width) <= BarTokens.thickness ? [] : [`[surface] frameWidth ${width} is not from 0 to the bar's thickness`];
    }

    Component.onCompleted: Config.addCheck(root._problems)
}
