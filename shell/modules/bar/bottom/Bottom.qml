import QtQuick
import qs.modules.bar

// The first written is the lowest.
Zone {
    stacking: Zone.FromBottom

    Group {
        NetworkStatus {}
        BluetoothStatus {}
        PowerStatus {}
    }
    Group {
        TrayIcons {}
    }
    Clock {}
}
