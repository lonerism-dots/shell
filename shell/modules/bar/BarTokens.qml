pragma Singleton

import QtQuick
import qs.components
import qs.services

QtObject {
    id: root

    readonly property int thickness: Appearance.scaled(40)
    readonly property bool enabled: Config.values.bar?.enabled ?? true
    // The size an item grows from and shrinks to, around its center.
    readonly property real absentShare: 0.4
    readonly property int maxShownWorkspaces: 20

    function _problems(values) {
        const shown = values.workspaces?.shown;
        return shown >= 0 && shown <= root.maxShownWorkspaces ? [] : [`[workspaces] shown ${shown} is not from 0 to ${root.maxShownWorkspaces}`];
    }

    Component.onCompleted: Config.addCheck(root._problems)
}
