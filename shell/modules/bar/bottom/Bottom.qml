import QtQuick
import qs.modules.bar
import qs.services

// The first written is the lowest.
Zone {
    stacking: Zone.FromBottom

    Group {
        NetworkStatus {}
        BluetoothStatus {}
        PowerStatus {}
    }
    Group {
        model: Tray.items
        delegate: TrayIcon {}
    }
    Clock {}
}
