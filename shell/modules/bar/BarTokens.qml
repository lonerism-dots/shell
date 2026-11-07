pragma Singleton

import QtQuick
import qs.components
import qs.services

QtObject {
    id: root

    readonly property int thickness: Appearance.scaled(40)
    readonly property bool enabled: Config.value("bar.enabled") ?? true
    // The size an item grows from and shrinks to, around its center.
    readonly property real absentShare: 0.4
}
