pragma Singleton

import QtQuick
import QtCore
import Quickshell

Singleton {
    id: root

    // --- SYSTEM ---

    readonly property string home: root._path(StandardPaths.HomeLocation)
    readonly property string config: root._path(StandardPaths.GenericConfigLocation)
    readonly property string cache: root._path(StandardPaths.GenericCacheLocation)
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

    // A path as the user writes it in config.toml: absolute, under the home
    // directory after "~/", or relative to the directory of config.toml, with
    // $NAME and ${NAME} for variables. An unset variable stays as written.
    function absoluteFilePath(path) {
        const expanded = path.replace(/^~(?=\/)|\$([A-Za-z_]\w*)|\$\{([A-Za-z_]\w*)\}/g, (written, name, braced) => written === "~" ? root.home : root._variable(name ?? braced) ?? written);
        return expanded.startsWith("/") ? expanded : `${root.appConfig}/${expanded}`;
    }

    // The XDG directories have a value even when their variable is unset.
    function _variable(name) {
        switch (name) {
        case "HOME":
            return root.home;
        case "XDG_CACHE_HOME":
            return root.cache;
        case "XDG_CONFIG_HOME":
            return root.config;
        case "XDG_DATA_HOME":
            return root.data;
        case "XDG_STATE_HOME":
            return root.state;
        default:
            return Quickshell.env(name);
        }
    }
}
