pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth as Bluez

// The default Bluetooth adapter and whether a device is connected through it.
Singleton {
    id: root

    readonly property var _adapter: Bluez.Bluetooth.defaultAdapter

    readonly property bool present: root._adapter !== null
    readonly property bool enabled: root._adapter?.enabled ?? false
    readonly property bool connected: root.enabled && root._adapter.devices.values.some(device => device.connected)
}
