pragma ComponentBehavior: Bound
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Lonerism
import qs.services

// Thematization of User Applications.
Singleton {
    id: root

    readonly property string output: Paths.appState + "/current/theme"
    // The theme the files in `output` come from; empty without files.
    readonly property string current: root._current
    readonly property string fallbackId: Config.defaults.appearance?.theme ?? ""

    signal filesChanged

    // The file `name` of the default theme, built only from shipped files;
    // null without one.
    function defaultFile(name) {
        const directory = root._directoryOf(root._shippedRoot, root.fallbackId);
        if (!directory || !root._readManifest(directory).fields)
            return null;
        const template = Templating.templates([directory, root._shippedTemplates])[name];
        return template ? Templating.fill(template, root._themeColors(`${directory}/colors.toml`)) : null;
    }

    // --- THEMES ---

    readonly property int _schemaVersion: 2
    readonly property string _userRoot: Paths.appConfig + "/themes"
    readonly property string _shippedRoot: Quickshell.shellDir + "/../default/lonerism/themes"
    readonly property list<string> _roots: [root._userRoot, root._shippedRoot]
    readonly property var _idPattern: /^[a-z0-9]+(-[a-z0-9]+)*$/
    // An id passes with an invalid manifest too, so that the theme's own
    // notification says what is wrong.
    readonly property string _chosenId: Config.value("appearance.theme", {
        check: id => root._ids.length === 0 || root._ids.includes(id),
        allowed: "the name of an installed theme"
    }) ?? ""

    property string _current: ""
    property string _followedId: ""
    property var _ids: []
    // Each id's theme directories, the user's before the shipped one.
    property var _themeDirectories: ({})
    property var _duplicates: ({})
    // The roots and every subdirectory's manifest.json, present or not.
    property var _scanPaths: []
    property string _appliedSources: ""

    function _isTable(value) {
        return typeof value === "object" && value !== null && value.constructor !== Array;
    }

    // { fields } of a valid manifest, otherwise { reason }.
    function _manifest(text) {
        const invalid = reason => ({
                    reason
                });
        const document = Json.read(text);
        if (!document.ok)
            return invalid(`line ${document.errorLine}: ${document.reason}`);
        const manifest = document.value;
        if (!root._isTable(manifest))
            return invalid("it is not an object");
        if (typeof manifest.name !== "string" || !manifest.name)
            return invalid("it needs a name");
        if (typeof manifest.version !== "string" || !manifest.version)
            return invalid("it needs a version");
        if (!Number.isInteger(manifest.schemaVersion))
            return invalid("it needs a schemaVersion, a whole number");
        if (manifest.schemaVersion > root._schemaVersion)
            return invalid("it needs a newer Lonerism");
        if (manifest.author !== undefined && typeof manifest.author !== "string")
            return invalid("its author must be text");
        if (manifest.description !== undefined && typeof manifest.description !== "string")
            return invalid("its description must be text");
        return {
            fields: manifest
        };
    }

    function _readManifest(directory) {
        const file = Files.read(`${directory}/manifest.json`);
        return file.ok ? root._manifest(file.text) : {
            reason: "it cannot be read"
        };
    }

    function _manifestId(path) {
        const file = Files.read(path);
        if (!file.ok)
            return "";
        const document = Json.read(file.text);
        const id = document.ok && root._isTable(document.value) ? document.value.id : undefined;
        return typeof id === "string" && root._idPattern.test(id) ? id : "";
    }

    function _directoryOf(themesRoot, id) {
        const directories = Files.directories(themesRoot).map(name => `${themesRoot}/${name}`);
        return directories.find(directory => root._manifestId(`${directory}/manifest.json`) === id);
    }

    function _fileIn(directories, name) {
        const found = directories.find(directory => Files.files(directory).includes(name));
        return found ? `${found}/${name}` : "";
    }

    // Only ids: the chosen theme's manifest is checked as it is applied.
    function _scan() {
        const themeDirectories = {};
        const duplicates = {};
        const scanPaths = [...root._roots];
        for (const themesRoot of root._roots) {
            const found = {};
            for (const name of Files.directories(themesRoot)) {
                const manifest = `${themesRoot}/${name}/manifest.json`;
                scanPaths.push(manifest);
                const id = root._manifestId(manifest);
                if (id)
                    found[id] = [...(found[id] ?? []), `${themesRoot}/${name}`];
            }
            // Two directories of one id in one root make no theme; across
            // roots, the directories of one id make one theme.
            for (const [id, directories] of Object.entries(found)) {
                if (directories.length > 1)
                    duplicates[id] = directories;
                else
                    themeDirectories[id] = [...(themeDirectories[id] ?? []), directories[0]];
            }
        }
        for (const id of Object.keys(duplicates))
            delete themeDirectories[id];
        root._themeDirectories = themeDirectories;
        root._duplicates = duplicates;
        root._scanPaths = scanPaths;
        const ids = [...Object.keys(themeDirectories), ...Object.keys(duplicates)];
        if (JSON.stringify(ids) !== JSON.stringify(root._ids))
            root._ids = ids;
        root._watch();
    }

    function _sourcePaths(id) {
        const directories = root._themeDirectories[id] ?? [];
        if (directories.length === 0)
            return [];
        const colors = directories.map(directory => `${directory}/colors.toml`);
        const templates = Object.values(root._themeTemplates(directories));
        return [`${directories[0]}/manifest.json`, ...colors, ...directories, ...root._sharedTemplates, ...templates];
    }

    function _sourcesText(id) {
        return JSON.stringify(root._sourcePaths(id).map(path => [path, Files.read(path).text]));
    }

    function _watch() {
        Files.watch("theming", [...new Set([...root._scanPaths, ...root._sourcePaths(root._chosenId)])], true);
    }

    function _apply(id) {
        if (root._duplicates[id]) {
            Reporter.report("theme", "duplicateId", {
                id,
                directories: root._duplicates[id].join(", ")
            });
            return false;
        }
        const directories = root._themeDirectories[id] ?? [];
        if (directories.length === 0)
            return false;
        const manifest = root._readManifest(directories[0]);
        if (!manifest.fields) {
            Reporter.report("theme", "invalidManifest", {
                file: `${directories[0]}/manifest.json`,
                reason: manifest.reason
            });
            return false;
        }
        const colorsFile = root._fileIn(directories, "colors.toml");
        const colors = colorsFile ? root._themeColors(colorsFile) : {};

        Files.removeDirectory(root._staging);
        for (const [file, template] of Object.entries(root._themeTemplates(directories))) {
            const text = Templating.fill(template, colors);
            if (text !== null)
                root._stage(file, text);
        }
        const staged = Files.files(root._staging).length > 0;
        let replaced = Files.removeDirectory(root.output);
        if (replaced && staged)
            replaced = Files.rename(root._staging, root.output);
        if (!replaced) {
            Reporter.report("theme", "notWritten", {
                reason: "they cannot be replaced"
            });
            return false;
        }
        root._current = id;
        root._runSnippets(root._snippets());
        return true;
    }

    function _applyChosen() {
        Reporter.forget("theme");
        // The watch is set before the files are read, so no change between the
        // two is lost.
        root._watch();
        root._appliedSources = root._sourcesText(root._chosenId);
        const applied = root._apply(root._chosenId) || (root.fallbackId !== root._chosenId && root._apply(root.fallbackId));
        if (!applied) {
            Files.removeDirectory(root.output);
            root._current = "";
        }
        root.filesChanged();
    }

    // The id also changes while the singleton is created, and
    // Component.onCompleted follows that one itself.
    function _followChosen() {
        if (root._chosenId === root._followedId)
            return;
        root._followedId = root._chosenId;
        root._applyChosen();
    }

    function _followSources(changedPaths) {
        if (changedPaths.some(path => root._scanPaths.includes(path)))
            root._scan();
        if (root._sourcesText(root._chosenId) !== root._appliedSources)
            root._applyChosen();
    }

    // Not at once: called directly, the chosen theme does not apply at the
    // start, as the Restart checks in tests/check-config.sh show.
    on_ChosenIdChanged: Qt.callLater(root._followChosen)
    Component.onCompleted: {
        root._scan();
        root._followChosen();
    }

    readonly property Connections _files: Connections {
        target: Files

        function onChanged(key, changedPaths) {
            if (key === "theming")
                root._followSources(changedPaths);
        }
    }

    // --- GENERATION ---

    readonly property string _shippedTemplates: root._shippedRoot + "/.templates"
    // Templates for every theme, the user's before the shipped ones.
    readonly property list<string> _sharedTemplates: [root._userRoot + "/.templates", root._shippedTemplates]
    readonly property string _staging: Paths.appState + "/next/theme"

    function _themeColors(path) {
        const file = Files.read(path);
        if (!file.ok)
            return {};
        const document = Toml.read(file.text);
        if (!document.ok) {
            Reporter.report("theme", "invalidColors", {
                file: path,
                reason: `line ${document.errorLine}: ${document.reason}`
            });
            return {};
        }
        return root._isTable(document.value.colors) ? document.value.colors : {};
    }

    function _themeTemplates(directories) {
        return Templating.templates([...directories, ...root._sharedTemplates]);
    }

    function _stage(name, text) {
        const written = Files.write(`${root._staging}/${name}`, text);
        if (!written.ok)
            Reporter.report("theme", "notWritten", {
                reason: written.reason
            });
    }

    // --- SNIPPETS ---

    readonly property string _snippetDirectory: Paths.appConfig + "/snippets/themes"
    readonly property string _snippetList: root._snippetDirectory + "/init.txt"
    readonly property int _normalExit: 0 // QProcess::NormalExit.

    property var _snippetQueue: []
    // The scripts that replace the queue once the running one ends, or null.
    property var _snippetsNext: null
    property bool _snippetStarted: false

    function _snippets() {
        const names = Files.read(root._snippetList).text.split("\n").map(line => line.trim());
        return names.filter(name => name).map(name => `${root._snippetDirectory}/${name}`);
    }

    // Called while a script runs, it lets that one end, then starts `paths`.
    function _runSnippets(paths) {
        Reporter.forget("snippets");
        if (snippet.running) {
            root._snippetsNext = paths;
            return;
        }
        root._snippetQueue = paths;
        root._runNextSnippet();
    }

    function _runNextSnippet() {
        if (root._snippetsNext !== null) {
            root._snippetQueue = root._snippetsNext;
            root._snippetsNext = null;
        }
        const path = root._snippetQueue.shift();
        if (path === undefined)
            return;
        root._snippetStarted = false;
        snippet.command = [path];
        snippet.running = true;
    }

    readonly property Process _snippet: Process {
        id: snippet

        onStarted: root._snippetStarted = true
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 || exitStatus !== root._normalExit)
                Reporter.report("snippets", "failed", {
                    file: snippet.command[0],
                    code: exitCode
                });
        }
        // A script that cannot start gives no `started` or `exited`.
        onRunningChanged: {
            if (running)
                return;
            if (!root._snippetStarted)
                Reporter.report("snippets", "notStarted", {
                    file: snippet.command[0]
                });
            root._runNextSnippet();
        }
    }
}
