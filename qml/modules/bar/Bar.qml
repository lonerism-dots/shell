import QtQuick
import qs.modules.core
import qs.modules.bar.start
import qs.modules.bar.center
import qs.modules.bar.end
import qs.services

Item {
    id: root

    required property string screenName
    required property real startInset
    required property real endInset

    visible: BarTokens.enabled

    Zone {
        anchors.fill: parent
        orientation: CoreTokens.axis
        screenName: root.screenName
        startInset: root.startInset
        endInset: root.endInset
        start: [
            Logo {},
            Group {
                Workspaces {}
            }
        ]
        center: [
            WindowTitle {}
        ]
        end: [
            Clock {},
            Group {
                model: Tray.items
                delegate: TrayIcon {}
            },
            Group {
                NetworkStatus {}
                BluetoothStatus {}
                PowerStatus {}
            }
        ]
    }
}
