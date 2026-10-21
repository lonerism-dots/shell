pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking

// The connection the shell shows: wired before wifi, the strength of the wifi
// network in use and whether the connection reaches the internet.
Singleton {
    id: root

    readonly property var _devices: Networking.devices.values
    readonly property var _wired: root._devices.find(device => device.type === DeviceType.Wired && device.connected) ?? null
    readonly property var _wifi: root._devices.find(device => device.type === DeviceType.Wifi) ?? null
    readonly property var _wifiNetwork: root._wifi?.networks.values.find(network => network.connected) ?? null

    // "wired", "wifi" or "none".
    readonly property string kind: root._wired ? "wired" : root._wifiNetwork ? "wifi" : "none"
    readonly property bool wifiEnabled: Networking.wifiEnabled
    // From 0 to 1; 0 without a wifi network in use.
    readonly property real strength: root._wifiNetwork?.signalStrength ?? 0
    // True too while the connectivity is not known, so nothing claims a
    // missing internet it has not seen.
    readonly property bool online: Networking.connectivity === NetworkConnectivity.Full || Networking.connectivity === NetworkConnectivity.Unknown
}
