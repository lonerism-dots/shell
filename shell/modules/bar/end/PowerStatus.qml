import QtQuick
import qs.components
import qs.modules.bar
import qs.services

BarItem {
    id: root

    implicitWidth: root.available
    implicitHeight: root.available

    Icon {
        name: Power.profile === Power.Saver ? "eco" : Power.profile === Power.Performance ? "speed" : "balance"
        iconStyle: Appearance.IconStyle {
            size: root.available
            weight: Appearance.type.weight.regular
            color: Theme.content.secondary
        }
    }
}
