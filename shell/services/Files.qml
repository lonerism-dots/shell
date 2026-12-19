pragma Singleton

import QtQuick
import Quickshell
import Lonerism as Plugin

Singleton {
    id: root

    signal changed(string key, list<string> changedPaths)

    function directories(path) {
        return root._fileSystem.directories(path);
    }

    function files(path) {
        return root._fileSystem.files(path);
    }

    function read(path) {
        return root._fileSystem.read(path);
    }

    function write(path, text) {
        return root._fileSystem.write(path, text);
    }

    function remove(path) {
        return root._fileSystem.remove(path);
    }

    function rename(path, newPath) {
        return root._fileSystem.rename(path, newPath);
    }

    function removeDirectory(path) {
        return root._fileSystem.removeDirectory(path);
    }

    function isFile(path) {
        return root._fileSystem.isFile(path);
    }

    // A changed signal also follows registration of a new set of paths.
    function watch(key, paths, compareContent = false) {
        root._fileSystem.watch(key, paths, compareContent);
    }

    function unwatch(key) {
        root._fileSystem.unwatch(key);
    }

    readonly property Plugin.FileSystem _fileSystem: Plugin.FileSystem {
        onChanged: (key, changedPaths) => root.changed(key, changedPaths)
    }
}
