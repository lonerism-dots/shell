pragma Singleton

import QtQuick
import Quickshell
import Lonerism as Plugin

// The user's config.toml over default/lonerism/config.toml, which lists the
// keys and their defaults.
Singleton {
    id: root

    // default/lonerism/config.toml alone.
    readonly property var defaults: root._defaults

    readonly property string _defaultsPath: Quickshell.shellDir + "/../default/lonerism/config.toml"
    readonly property string _userPath: Paths.appConfig + "/config.toml"
    readonly property var _ruleNames: ["choices", "whole", "min", "max", "check", "allowed"]

    property var _defaults: ({})
    readonly property var _emptyDocument: ({
            value: {},
            lines: {}
        })
    property var _user: root._emptyDocument
    // The text the values above come from; null without a file.
    property var _userText: null

    // `check` tests the value; `allowed` tells the user what `check` takes.
    // Bindings call this, so it assigns no property: that would rerun them.
    function value(key, rules = {}) {
        const fallback = root._reference(key);
        const unknownRule = Object.keys(rules).find(name => !root._ruleNames.includes(name));
        if (unknownRule) {
            Reporter.report("config", "unknownRule", {
                key,
                rule: unknownRule
            });
            return fallback;
        }
        const written = root._lookup(root._user.value, key.split("."), 0, "", true);
        if (!written)
            return fallback;
        if (root._fits(written.value, fallback, rules))
            return written.value;
        Reporter.report("config", "invalidValue", {
            line: root._user.lines[written.key],
            key: written.key,
            allowed: root._allowed(fallback, rules)
        });
        return fallback;
    }

    function _lookup(table, parts, index = 0, path = "", checkSchema = false) {
        if (index === parts.length)
            return {
                value: table,
                key: path
            };
        if (typeof table !== "object" || table === null || table.constructor === Array)
            return null;
        const name = parts[index];
        const prefix = path ? `${path}.` : "";
        if (Object.prototype.hasOwnProperty.call(table, name)) {
            const exact = root._lookup(table[name], parts, index + 1, prefix + name, checkSchema);
            if (exact)
                return exact;
        }
        if (name === "*" || !Object.prototype.hasOwnProperty.call(table, "*"))
            return null;
        const wildcard = `${prefix}*`;
        if (checkSchema && root._reference(wildcard) === undefined)
            return null;
        return root._lookup(table["*"], parts, index + 1, wildcard, checkSchema);
    }

    function _reference(key) {
        return root._lookup(root._defaults, key.split("."))?.value;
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
        case "object":
            if (fallback?.constructor !== Array || value?.constructor !== Array)
                return false;
            break;
        default:
            return false;
        }
        return !rules.check || rules.check(value);
    }

    // What the rules take, in words for the user.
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
        if (fallback?.constructor === Array)
            return "an array";
        return "text";
    }

    function _reportUnknown(table, lines, path) {
        for (const name of Object.keys(table)) {
            const key = path ? `${path}.${name}` : name;
            const reference = root._reference(key);
            if (reference === undefined) {
                Reporter.report("config", "unknownKey", {
                    line: lines[key],
                    key
                });
            } else if (typeof reference === "object" && reference.constructor !== Array) {
                // Array.isArray is false for a list from the plugin.
                if (typeof table[name] === "object" && table[name] !== null && table[name].constructor !== Array)
                    root._reportUnknown(table[name], lines, key);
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
        const file = Files.read(root._defaultsPath);
        if (!file.ok) {
            Reporter.report("config", "invalidFile", {
                reason: `${root._defaultsPath}: ${file.reason}`
            });
            return;
        }
        const document = Plugin.Toml.read(file.text);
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

    function _loadUser() {
        const file = Files.read(root._userPath);
        if (file.ok || file.missing) {
            root._readUser(file.ok ? file.text : null);
            return;
        }
        root._userText = null;
        Reporter.forget("config");
        Reporter.report("config", "invalidFile", {
            reason: `${root._userPath}: ${file.reason}`
        });
        root._user = root._emptyDocument;
    }

    // `text` is null when there is no file. The same text changes nothing.
    function _readUser(text) {
        if (text === root._userText)
            return;
        root._userText = text;
        Reporter.forget("config");
        const document = Plugin.Toml.read(text ?? "");
        if (!document.ok) {
            Reporter.report("config", "invalidFile", {
                reason: `${root._userPath}:${document.errorLine}: ${document.reason}`
            });
            root._user = root._emptyDocument;
            return;
        }
        root._reportUnknown(document.value, document.lines, "");
        root._user = document;
    }

    Component.onCompleted: {
        root._readDefaults();
        root._loadUser();
        Files.watch("config.defaults", [root._defaultsPath]);
        Files.watch("config.user", [root._userPath], true);
    }

    readonly property Connections _files: Connections {
        target: Files

        function onChanged(key) {
            if (key === "config.defaults")
                root._readDefaults();
            else if (key === "config.user")
                root._loadUser();
        }
    }
}
