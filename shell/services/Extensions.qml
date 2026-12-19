pragma Singleton

import QtQuick
import Quickshell
import Lonerism as Plugin

Singleton {
    id: root

    readonly property var entries: root._entries

    readonly property string _directory: Paths.appData + "/extensions"
    readonly property string _registry: root._directory + "/extensions.toml"
    readonly property int _schemaVersion: 1
    readonly property var _idPattern: /^[a-z0-9]+(-[a-z0-9]+)*$/

    property var _entries: ({})

    function _isTable(value) {
        return typeof value === "object" && value !== null && value.constructor !== Array;
    }

    function _manifest(path, id, type) {
        const file = Files.read(path);
        if (!file.ok)
            return {
                reason: file.reason
            };
        const document = Plugin.Toml.read(file.text);
        if (!document.ok)
            return {
                reason: `line ${document.errorLine}: ${document.reason}`
            };
        const manifest = document.value;
        if (manifest.id !== id || manifest.type !== type)
            return {
                reason: "its id or type differs from the registry"
            };
        if (typeof manifest.name !== "string" || !manifest.name || typeof manifest.author !== "string" || !manifest.author)
            return {
                reason: "it needs a name and an author"
            };
        if (manifest.schemaVersion !== root._schemaVersion)
            return {
                reason: "its schemaVersion is unsupported"
            };
        if (manifest.description !== undefined && typeof manifest.description !== "string")
            return {
                reason: "its description must be text"
            };
        return {
            manifest
        };
    }

    function _load() {
        Reporter.forget("extensions");
        const entries = Object.create(null);
        const paths = [root._registry];
        const file = Files.read(root._registry);
        const document = file.ok ? Plugin.Toml.read(file.text) : null;
        if (!file.ok || !document.ok) {
            if (!file.missing)
                Reporter.report("extensions", "invalidRegistry", {
                    file: root._registry,
                    reason: file.ok ? `line ${document.errorLine}: ${document.reason}` : file.reason
                });
        } else {
            for (const [id, entry] of Object.entries(document.value)) {
                if (!root._idPattern.test(id) || !root._isTable(entry) || typeof entry.type !== "string" || !root._idPattern.test(entry.type) || typeof entry.enabled !== "boolean") {
                    Reporter.report("extensions", "invalidEntry", {
                        id
                    });
                    continue;
                }
                const relative = entry.path ?? id;
                if (typeof relative !== "string" || !relative || relative.startsWith("/")) {
                    Reporter.report("extensions", "invalidEntry", {
                        id
                    });
                    continue;
                }
                const directory = `${root._directory}/${relative}`;
                const path = `${directory}/manifest.toml`;
                paths.push(path);
                const result = root._manifest(path, id, entry.type);
                if (!result.manifest) {
                    Reporter.report("extensions", "invalidManifest", {
                        file: path,
                        reason: result.reason
                    });
                    continue;
                }
                entries[id] = {
                    directory,
                    manifest: result.manifest,
                    enabled: entry.enabled
                };
            }
        }
        Files.watch("extensions", paths, true);
        if (JSON.stringify(root._entries) !== JSON.stringify(entries))
            root._entries = entries;
    }

    Component.onCompleted: root._load()

    readonly property Connections _files: Connections {
        target: Files

        function onChanged(key) {
            if (key === "extensions")
                root._load();
        }
    }
}
