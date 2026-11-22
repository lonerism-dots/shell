pragma ComponentBehavior: Bound
pragma Singleton

import QtQuick
import Quickshell
import Lonerism

Singleton {
    id: root

    signal changed(string key, list<string> changedPaths)

    function directories(path) {
        return root._backend.directories(path);
    }

    function files(path) {
        return root._backend.files(path);
    }

    function read(path) {
        return root._backend.read(path);
    }

    function write(path, text) {
        return root._backend.write(path, text);
    }

    function remove(path) {
        return root._backend.remove(path);
    }

    function rename(path, newPath) {
        return root._backend.rename(path, newPath);
    }

    function removeDirectory(path) {
        return root._backend.removeDirectory(path);
    }

    function isFile(path) {
        return root._backend.isFile(path);
    }

    // Each key has a watcher of its own, so callers keep their own quiet
    // moment and comparison.
    function watch(key, paths, compareContent = false) {
        const watcher = root._watchers[key] ?? root._watcher.createObject(root, {
            key
        });
        root._watchers[key] = watcher;
        watcher.compareContent = compareContent;
        watcher.paths = paths;
    }

    function unwatch(key) {
        root._watchers[key]?.destroy();
        delete root._watchers[key];
    }

    property var _watchers: ({})

    readonly property FilesBackend _backend: FilesBackend {}
    readonly property Component _watcher: Component {
        FileWatcher {
            id: watcher

            required property string key

            onChanged: changedPaths => root.changed(watcher.key, changedPaths)
        }
    }
}
