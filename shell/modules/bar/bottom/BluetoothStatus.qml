import QtQuick
import qs.components
import qs.modules.bar
import qs.services

// Bluetooth as an icon as wide as it is given: off, on, or with a device
// connected; nothing without an adapter.
BarItem {
    id: root

    readonly property int size: Bluetooth.present ? root.available : 0

    implicitWidth: root.size
    implicitHeight: root.size

    Icon {
        visible: Bluetooth.present
        name: !Bluetooth.enabled ? "bluetooth_disabled" : Bluetooth.connected ? "bluetooth_connected" : "bluetooth"
        style: Appearance.IconStyle {
            size: root.available
            weight: Appearance.type.weight.regular
            color: Theme.content.secondary
        }
    }
}
