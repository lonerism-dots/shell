pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth as Bluez

Singleton {
    id: root

    // #Hack(qmltypes): Quickshell types defaultAdapter by a name its qmltypes
    // do not declare; the disable goes once the names match.
    readonly property var _adapter: Bluez.Bluetooth.defaultAdapter // qmllint disable unresolved-type

    readonly property bool present: root._adapter !== null
    readonly property bool enabled: root._adapter?.enabled ?? false
    readonly property bool connected: root.enabled && root._adapter.devices.values.some(device => device.connected)
}
