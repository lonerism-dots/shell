import QtQuick
import qs.components
import qs.modules.bar
import qs.services

BarItem {
    id: root

    readonly property int size: Bluetooth.present ? root.available : 0

    implicitWidth: root.size
    implicitHeight: root.size

    Icon {
        name: !Bluetooth.enabled ? "bluetooth_disabled" : Bluetooth.connected ? "bluetooth_connected" : "bluetooth"
        iconStyle: Appearance.IconStyle {
            size: root.available
            weight: Appearance.type.weight.regular
            color: Theme.content.secondary
        }
    }
}
