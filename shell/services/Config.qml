pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Lonerism

// The person's config.toml over default/lonerism/config.toml, which lists the
// keys and their defaults.
Singleton {
    id: root

    // The person's lonerism directory, such as ~/.config/lonerism.
    readonly property string directory: String(Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/lonerism"
    // default/lonerism/config.toml alone.
    readonly property var defaults: root._defaults

    readonly property string _defaultsPath: Quickshell.shellDir + "/../default/lonerism/config.toml"
    readonly property string _userPath: root.directory + "/config.toml"
    readonly property var _ruleNames: ["choices", "whole", "min", "max", "check", "allowed"]

    property var _defaults: ({})
    // The last parsed file of the person: its `value` and each key's `lines`,
    // in one property so that a binding never sees the lines of another file.
    property var _user: ({
            value: {},
            lines: {}
        })
    // The text the values above come from; null without a file.
    property var _userText: null
    // The last value of each key its rules took.
    readonly property var _lastGood: ({})

    // The value of the dotted `key`, for a binding, so that it follows the file
    // and whatever `rules` read: `choices`, `whole`, `min`, `max`, `check`, a
    // function of the value, and `allowed`, the person's words for what `check`
    // takes. Each key is read in one place, with its name written out:
    // tests/check-config.sh looks for it.
    // #Warning: this runs inside bindings, so it assigns no property: an
    // assignment here would evaluate them again.
    function value(key, rules = {}) {
        const fallback = root._at(root._defaults, key);
        const unknownRule = Object.keys(rules).find(name => !root._ruleNames.includes(name));
        if (unknownRule) {
            Reporter.report("config", "unknownRule", {
                key,
                rule: unknownRule
            });
            return fallback;
        }
        const written = root._at(root._user.value, key);
        if (written === undefined) {
            delete root._lastGood[key];
            return fallback;
        }
        if (root._fits(written, fallback, rules)) {
            root._lastGood[key] = written;
            return written;
        }
        Reporter.report("config", "invalidValue", {
            line: root._user.lines[key],
            key,
            allowed: root._allowed(fallback, rules)
        });
        const last = root._lastGood[key];
        return last !== undefined && root._fits(last, fallback, rules) ? last : fallback;
    }

    function _at(table, key) {
        return key.split(".").reduce((inner, name) => inner?.[name], table);
    }

    function _fits(value, fallback, rules) {
        switch (typeof value) {
        case "number":
            if (!Number.isFinite(value))
                return false;
            if (typeof fallback !== "number" && rules.min === undefined && rules.max === undefined)
                return false;
            if (rules.whole && !Number.isInteger(value))
                return false;
            if (value < rules.min || value > rules.max)
                return false;
            break;
        case "string":
            if (typeof fallback !== "string" && !rules.choices)
                return false;
            if (rules.choices && !rules.choices.includes(value))
                return false;
            break;
        case "boolean":
            if (typeof fallback !== "boolean")
                return false;
            break;
        default:
            return false;
        }
        return !rules.check || rules.check(value);
    }

    // What the rules take, in the person's words.
    function _allowed(fallback, rules) {
        if (rules.allowed)
            return rules.allowed;
        const parts = [];
        if (rules.choices)
            parts.push(rules.choices.map(choice => `"${choice}"`).join(", ").replace(/, ([^,]*)$/, " or $1"));
        const whole = rules.whole ? "whole numbers " : "";
        if (rules.min !== undefined && rules.max !== undefined)
            parts.push(`${whole}${rules.min} to ${rules.max}`);
        else if (rules.min !== undefined)
            parts.push(`${whole}${rules.min} or more`);
        else if (rules.max !== undefined)
            parts.push(`${whole}${rules.max} or less`);
        if (parts.length > 0)
            return parts.join(" or ");
        if (typeof fallback === "boolean")
            return "true or false";
        if (typeof fallback === "number")
            return rules.whole ? "a whole number" : "a number";
        return "text";
    }

    function _reportUnknown(table, known, lines, path) {
        for (const name of Object.keys(table)) {
            const key = path ? `${path}.${name}` : name;
            const reference = known[name];
            if (reference === undefined) {
                Reporter.report("config", "unknownKey", {
                    line: lines[key],
                    key
                });
            } else if (typeof reference === "object") {
                // Array.isArray is false for a list from the backend.
                if (typeof table[name] === "object" && table[name].constructor !== Array)
                    root._reportUnknown(table[name], reference, lines, key);
                else
                    Reporter.report("config", "invalidValue", {
                        line: lines[key],
                        key,
                        allowed: "a table"
                    });
            }
        }
    }

    function _readDefaults() {
        const text = defaultsFile.text();
        const document = Toml.read(text);
        if (!document.ok) {
            Reporter.report("config", "invalidFile", {
                reason: `${root._defaultsPath}:${document.errorLine}: ${document.reason}`
            });
            return;
        }
        // An editor empties the file first when it saves it, and the watch
        // reads it again once it is written.
        if (Object.keys(document.value).length > 0)
            root._defaults = document.value;
        else if (Object.keys(root._defaults).length === 0)
            Reporter.report("config", "invalidFile", {
                reason: `${root._defaultsPath} is empty`
            });
    }

    // `text` is null when there is no file. The same text changes nothing, as
    // when the start and the file's first load both give it.
    function _readUser(text) {
        if (text === root._userText)
            return;
        root._userText = text;
        Reporter.forget("config");
        const document = Toml.read(text ?? "");
        if (!document.ok) {
            Reporter.report("config", "invalidFile", {
                reason: `${root._userPath}:${document.errorLine}: ${document.reason}`
            });
            return;
        }
        root._reportUnknown(document.value, root._defaults, document.lines, "");
        root._user = document;
    }

    Component.onCompleted: {
        root._readDefaults();
        const text = userFile.text();
        if (userFile.loaded)
            root._readUser(text);
    }

    readonly property FileView _defaultsFile: FileView {
        id: defaultsFile

        path: root._defaultsPath
        blockLoading: true
        watchChanges: true

        onFileChanged: reload()
        onLoaded: root._readDefaults()
        onLoadFailed: error => Reporter.report("config", "invalidFile", {
                reason: `${root._defaultsPath}: ${FileViewError.toString(error)}`
            })
    }

    readonly property FileView _userFile: FileView {
        id: userFile

        path: root._userPath
        blockLoading: true
        printErrors: false

        onLoaded: root._readUser(text())
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                root._readUser(null);
                return;
            }
            root._userText = null;
            Reporter.forget("config");
            Reporter.report("config", "invalidFile", {
                reason: `${root._userPath}: ${FileViewError.toString(error)}`
            });
        }
    }

    readonly property FileWatcher _userWatcher: FileWatcher {
        paths: [root._userPath]
        compareContent: true

        onChanged: userFile.reload()
    }
}
