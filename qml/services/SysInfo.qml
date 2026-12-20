pragma Singleton

import QtQuick
import Quickshell
import Lonerism as Plugin

// The host name is read once, when the shell starts.
Singleton {
    id: root

    readonly property string productType: root._sysInfo.productType
    readonly property string host: root._sysInfo.machineHostName
    readonly property string user: Quickshell.env("USER") ?? ""

    readonly property Plugin.SysInfo _sysInfo: Plugin.SysInfo {}
}
