import QtQuick
import qs.modules.bar

// The first written is the lowest.
Zone {
    origin: "bottom"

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
