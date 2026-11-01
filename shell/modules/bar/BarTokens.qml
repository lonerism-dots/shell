pragma Singleton

import QtQuick
import qs.components
import qs.services

QtObject {
    id: root

    readonly property int thickness: Appearance.scaled(40)
    readonly property bool enabled: Config.value("bar.enabled") ?? true
    // Read here, as the tray's icons exist only while there is a tray item.
    readonly property bool trayMonochrome: Config.value("bar.trayMonochrome") ?? false
    // The size an item grows from and shrinks to, around its center.
    readonly property real absentShare: 0.4
}
