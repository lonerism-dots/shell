pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking as Networking

Singleton {
    id: root

    // #Hack(qmltypes): Quickshell describes UntypedObjectModel as opaque, so
    // `values` is unknown to qmllint; the disable goes once its qmltypes list it.
    readonly property var _devices: Networking.Networking.devices.values // qmllint disable missing-property
    readonly property var _wired: root._devices.find(device => device.type === Networking.DeviceType.Wired && device.connected) ?? null
    readonly property var _wifi: root._devices.find(device => device.type === Networking.DeviceType.Wifi) ?? null
    readonly property var _wifiNetwork: root._wifi?.networks.values.find(network => network.connected) ?? null

    enum Kind {
        Wired,
        Wifi,
        Disconnected
    }

    readonly property int kind: root._wired ? Network.Wired : root._wifiNetwork ? Network.Wifi : Network.Disconnected
    readonly property bool wifiEnabled: Networking.Networking.wifiEnabled
    // From 0 to 1; 0 without a wifi network in use.
    readonly property real strength: root._wifiNetwork?.signalStrength ?? 0
    // True too while the connectivity is not known, so nothing claims a
    // missing internet it has not seen.
    readonly property bool online: Networking.Networking.connectivity === Networking.NetworkConnectivity.Full || Networking.Networking.connectivity === Networking.NetworkConnectivity.Unknown
}
