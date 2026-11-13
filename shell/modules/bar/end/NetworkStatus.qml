import QtQuick
import qs.components
import qs.modules.bar
import qs.services

BarItem {
    id: root

    readonly property list<string> fans: ["signal_wifi_0_bar", "network_wifi_1_bar", "network_wifi_2_bar", "network_wifi_3_bar", "network_wifi"]

    implicitWidth: root.available
    implicitHeight: root.available

    Icon {
        name: {
            if (Network.kind === Network.Wired)
                return "cable";
            if (Network.kind === Network.Disconnected)
                return "signal_wifi_off";
            if (!Network.online)
                return "signal_wifi_bad";
            return root.fans[Math.min(root.fans.length - 1, Math.floor(Network.strength * root.fans.length))];
        }
        iconStyle: Appearance.IconStyle {
            size: root.available
            weight: Appearance.type.weight.regular
            color: Theme.content.secondary
        }
    }
}
