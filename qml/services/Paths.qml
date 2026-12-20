pragma Singleton

import QtQuick
import QtCore
import Quickshell

Singleton {
    id: root

    // --- SYSTEM ---

    readonly property string config: root._path(StandardPaths.GenericConfigLocation)
    readonly property string data: root._path(StandardPaths.GenericDataLocation)
    readonly property string state: root._path(StandardPaths.GenericStateLocation)
    readonly property string runtime: root._path(StandardPaths.RuntimeLocation)

    // Qt gives a file URL; its pathname is the decoded local path.
    function _path(location) {
        return new URL(StandardPaths.writableLocation(location).toString()).pathname;
    }

    // --- SHELL ---

    readonly property string appConfig: root.config + "/lonerism"
    readonly property string appData: root.data + "/lonerism"
    readonly property string appState: root.state + "/lonerism"
}
