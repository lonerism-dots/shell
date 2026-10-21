import QtQuick
import qs.modules.bar

Zone {
    Clock {}
    Group {
        NetworkStatus {}
        BluetoothStatus {}
        PowerStatus {}
    }
}
