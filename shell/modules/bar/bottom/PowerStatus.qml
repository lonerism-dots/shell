import QtQuick
import qs.components
import qs.modules.bar
import qs.services

// The power profile as an icon as wide as it is given: a leaf for saving
// power, scales for balance, a gauge for performance.
BarItem {
    id: root

    implicitWidth: root.available
    implicitHeight: root.available

    Icon {
        name: Power.profile === "saver" ? "eco" : Power.profile === "performance" ? "speed" : "balance"
        style: Appearance.IconStyle {
            size: root.available
            weight: Appearance.type.weight.regular
            color: Theme.content.secondary
        }
    }
}
