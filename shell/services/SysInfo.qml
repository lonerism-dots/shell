pragma Singleton

import QtQuick
import Quickshell
import Lonerism

// The host name is read once, when the shell starts.
Singleton {
    id: root

    readonly property string productType: root._backend.productType
    readonly property string host: root._backend.machineHostName
    readonly property string user: Quickshell.env("USER") ?? ""

    readonly property SysInfoBackend _backend: SysInfoBackend {}
}
