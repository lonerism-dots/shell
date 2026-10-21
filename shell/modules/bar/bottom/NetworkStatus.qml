import QtQuick
import qs.components
import qs.modules.bar
import qs.services

// The connection as an icon as wide as it is given: a cable for wired, for wifi
// a fan filled as far as the signal reaches, a fan with a cross without the
// internet, and a crossed fan without a connection.
BarItem {
    id: root

    readonly property list<string> fans: ["signal_wifi_0_bar", "network_wifi_1_bar", "network_wifi_2_bar", "network_wifi_3_bar", "network_wifi"]

    implicitWidth: root.available
    implicitHeight: root.available

    Icon {
        name: {
            if (Network.kind === "wired")
                return "cable";
            if (Network.kind === "none")
                return "signal_wifi_off";
            if (!Network.online)
                return "signal_wifi_bad";
            return root.fans[Math.min(root.fans.length - 1, Math.floor(Network.strength * root.fans.length))];
        }
        style: Appearance.IconStyle {
            size: root.available
            weight: Appearance.type.weight.regular
            color: Theme.content.secondary
        }
    }
}
