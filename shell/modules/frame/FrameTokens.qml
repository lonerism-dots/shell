pragma Singleton

import QtQuick
import qs.components
import qs.modules.bar
import qs.services

QtObject {
    id: root

    readonly property var _width: Config.values.surface?.frameWidth
    readonly property int width: Appearance.scaled(root._isWidth(root._width) ? root._width : Config.defaults.surface?.frameWidth ?? 0)

    property var _logged: ({})

    on_WidthChanged: root._report()
    Component.onCompleted: root._report()

    // No thicker than the bar, so the bar's edge stays the bar's.
    function _isWidth(value) {
        return typeof value === "number" && value >= 0 && Appearance.scaled(value) <= BarTokens.thickness;
    }

    function _report() {
        if (root._width === undefined || root._isWidth(root._width) || root._logged[root._width])
            return;
        root._logged[root._width] = true;
        // #TODO (logs): report as a notification, once there are any.
        console.warn(`frame: [surface] frameWidth ${root._width} is not from 0 to the bar's thickness; ${Config.defaults.surface?.frameWidth} holds`);
    }
}
