pragma ComponentBehavior: Bound
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Lonerism as Plugin
import qs.services

Singleton {
    id: root

    readonly property string output: Paths.appState + "/current/theme"
    readonly property string current: root._current

    signal filesChanged

    readonly property string _chosenId: Config.value("appearance.theme", {
        check: id => root._themeEntry(id) !== null,
        allowed: "the ID of an enabled theme"
    }) ?? ""
    readonly property var _entry: root._themeEntry(root._chosenId)
    readonly property var _settings: ({
            disabledScripts: Config.value(`extension.theme.${root._chosenId}.disabledScripts`, {
                check: paths => Array.from(paths).every(root._resourceName),
                allowed: "a list of non-empty strings"
            }) ?? [],
            addedScripts: Config.value(`extension.theme.${root._chosenId}.addedScripts`, {
                check: paths => Array.from(paths).every(root._userPath),
                allowed: "a list of relative script paths"
            }) ?? [],
            disabledTemplates: Config.value(`extension.theme.${root._chosenId}.disabledTemplates`, {
                check: paths => Array.from(paths).every(root._resourceName),
                allowed: "a list of non-empty strings"
            }) ?? [],
            addedTemplates: Config.value(`extension.theme.${root._chosenId}.addedTemplates`, {
                check: paths => Array.from(paths).every(path => root._userPath(path) && root._templatePath(path)),
                allowed: "a list of relative paths to .tpl files"
            }) ?? []
        })
    readonly property string _staging: Paths.appState + "/next/theme"

    property string _current: ""
    property string _appliedSources: ""

    function _themeEntry(id) {
        const entry = Extensions.entries[id];
        return entry?.enabled && entry.manifest.type === "theme" ? entry : null;
    }

    function _isTable(value) {
        return typeof value === "object" && value !== null && value.constructor !== Array;
    }

    function _packagePath(path) {
        return typeof path === "string" && path.split("/").every(part => part && part !== "." && part !== "..");
    }

    function _userPath(path) {
        return root._resourceName(path) && !path.startsWith("/");
    }

    function _resourceName(path) {
        return typeof path === "string" && path.length > 0;
    }

    function _templatePath(path) {
        return typeof path === "string" && /[^/]+\.tpl$/.test(path) && ![".", ".."].includes(path.split("/").pop().slice(0, -4));
    }

    function _items(value, check) {
        if (value === undefined)
            return [];
        if (value?.constructor !== Array)
            return null;
        const items = Array.from(value);
        return items.every(check) ? items : null;
    }

    function _plan() {
        const entry = root._entry;
        if (!entry)
            return null;
        const theme = entry.manifest.theme;
        if (!root._isTable(theme))
            return {
                reason: "its manifest needs a theme table"
            };
        const templates = root._items(theme.templates, path => root._packagePath(path) && root._templatePath(path));
        const scripts = root._items(theme.scripts, root._packagePath);
        if (!templates)
            return {
                reason: "its templates must be a list of relative paths to .tpl files"
            };
        if (!scripts)
            return {
                reason: "its scripts must be a list of relative file paths"
            };
        const settings = root._settings;
        const disabledTemplates = Array.from(settings.disabledTemplates);
        const disabledScripts = Array.from(settings.disabledScripts);
        const themeTemplates = templates.filter(path => !disabledTemplates.includes(path)).map(path => `${entry.directory}/${path}`);
        const themeScripts = scripts.filter(path => !disabledScripts.includes(path)).map(path => `${entry.directory}/${path}`);
        const userTemplates = Array.from(settings.addedTemplates).map(path => `${Paths.appConfig}/${path}`);
        const userScripts = Array.from(settings.addedScripts).map(path => `${Paths.appConfig}/${path}`);
        return {
            colors: `${entry.directory}/colors.toml`,
            templates: Templating.templates([...userTemplates, ...themeTemplates]),
            scripts: [...themeScripts, ...userScripts]
        };
    }

    function _refresh() {
        const plan = root._plan();
        const paths = !plan || plan.reason ? [] : [plan.colors, ...Object.values(plan.templates), ...plan.scripts];
        Files.watch("theming", [...new Set(paths)], true);
        const files = paths.map(path => {
            const file = Files.read(path);
            return [path, file.ok, file.text, file.reason];
        });
        const sources = JSON.stringify([root._chosenId, root._entry, root._settings, files]);
        if (sources === root._appliedSources)
            return;
        root._appliedSources = sources;
        Reporter.forget("theme");
        if (!root._apply(plan)) {
            if (!Files.removeDirectory(root.output))
                Reporter.report("theme", "notWritten", {
                    reason: "the current files cannot be removed"
                });
            root._current = "";
            root._runScripts([]);
        }
        root.filesChanged();
    }

    function _apply(plan) {
        if (!plan)
            return false;
        if (plan.reason) {
            Reporter.report("theme", "invalidManifest", {
                file: `${root._entry.directory}/manifest.toml`,
                reason: plan.reason
            });
            return false;
        }
        const colors = root._themeColors(plan.colors);
        if (colors === null)
            return false;
        if (!Files.removeDirectory(root._staging)) {
            Reporter.report("theme", "notWritten", {
                reason: "the staging directory cannot be cleared"
            });
            return false;
        }
        for (const [file, template] of Object.entries(plan.templates)) {
            const text = Templating.fill(template, colors);
            if (text === null) {
                Reporter.report("theme", "invalidTemplate", {
                    file: template
                });
                continue;
            }
            const written = Files.write(`${root._staging}/${file}`, text);
            if (!written.ok) {
                Reporter.report("theme", "notWritten", {
                    reason: written.reason
                });
                return false;
            }
        }
        const staged = Files.files(root._staging).length > 0;
        if (!Files.removeDirectory(root.output) || (staged && !Files.rename(root._staging, root.output))) {
            Reporter.report("theme", "notWritten", {
                reason: "they cannot be replaced"
            });
            return false;
        }
        root._current = root._chosenId;
        root._runScripts(plan.scripts);
        return true;
    }

    function _themeColors(path) {
        const file = Files.read(path);
        if (file.missing)
            return {};
        const document = file.ok ? Plugin.Toml.read(file.text) : null;
        if (!file.ok || !document.ok) {
            Reporter.report("theme", "invalidColors", {
                file: path,
                reason: file.ok ? `line ${document.errorLine}: ${document.reason}` : file.reason
            });
            return null;
        }
        return root._isTable(document.value.colors) ? document.value.colors : {};
    }

    on_ChosenIdChanged: Qt.callLater(root._refresh)
    on_EntryChanged: Qt.callLater(root._refresh)
    on_SettingsChanged: Qt.callLater(root._refresh)
    Component.onCompleted: Qt.callLater(root._refresh)

    readonly property Connections _files: Connections {
        target: Files

        function onChanged(key) {
            if (key === "theming")
                root._refresh();
        }
    }

    // --- SCRIPTS ---

    readonly property int _normalExit: 0 // QProcess::NormalExit.

    property var _scriptQueue: []
    // The scripts that replace the queue once the running one ends, or null.
    property var _scriptsNext: null
    property bool _scriptStarted: false

    function _runScripts(paths) {
        Reporter.forget("themeScripts");
        if (script.running) {
            root._scriptsNext = paths;
            return;
        }
        root._scriptQueue = paths;
        root._runNextScript();
    }

    function _runNextScript() {
        if (root._scriptsNext !== null) {
            root._scriptQueue = root._scriptsNext;
            root._scriptsNext = null;
        }
        const path = root._scriptQueue.shift();
        if (path === undefined)
            return;
        root._scriptStarted = false;
        script.command = [path];
        script.running = true;
    }

    readonly property Process _script: Process {
        id: script

        onStarted: root._scriptStarted = true
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 || exitStatus !== root._normalExit)
                Reporter.report("themeScripts", "failed", {
                    file: script.command[0],
                    code: exitCode
                });
        }
        // A script that cannot start gives no `started` or `exited`.
        onRunningChanged: {
            if (running)
                return;
            if (!root._scriptStarted)
                Reporter.report("themeScripts", "notStarted", {
                    file: script.command[0]
                });
            root._runNextScript();
        }
    }
}
