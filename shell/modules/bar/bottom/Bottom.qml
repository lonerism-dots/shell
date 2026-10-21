import QtQuick
import qs.modules.bar

// From the bottom edge up, in the order written: the first is the lowest.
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
