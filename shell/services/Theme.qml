pragma ComponentBehavior: Bound
pragma Singleton

import QtQuick
import Quickshell
import Lonerism as Plugin
import qs.services

Singleton {
    id: root

    // The theme whose colors Lonerism shows.
    readonly property string current: root._current

    readonly property color surface: root._colors.surface ?? "transparent"
    readonly property Content content: Content {}
    readonly property Backdrop backdrop: Backdrop {}
    readonly property Pair accent: Pair {
        fill: root._colors.accent ?? "transparent"
        content: root._colors.accentContent ?? "transparent"
    }
    readonly property Pair critical: Pair {
        fill: root._colors.critical ?? "transparent"
        content: root._colors.criticalContent ?? "transparent"
    }

    component Content: QtObject {
        readonly property color active: root._colorStyle === "accent" ? (root._colors.accent ?? "transparent") : root._primary
        readonly property color primary: root._primary
        readonly property color secondary: root._colors.contentSecondary ?? "transparent"
        readonly property color tertiary: root._colors.contentTertiary ?? "transparent"
        readonly property color quaternary: root._colors.contentQuaternary ?? "transparent"
    }

    component Backdrop: QtObject {
        readonly property color hover: root._colors.backdropHover ?? "transparent"
        readonly property color press: root._colors.backdropPress ?? "transparent"
        readonly property color active: root._colors.backdropActive ?? "transparent"
    }

    component Pair: QtObject {
        required property color fill
        required property color content
    }

    readonly property list<string> _roles: ["surface", "contentPrimary", "contentSecondary", "contentTertiary", "contentQuaternary", "backdropHover", "backdropPress", "backdropActive", "accent", "accentContent", "critical", "criticalContent"]
    readonly property string _shellFile: "lonerism.toml"
    readonly property color _primary: root._colors.contentPrimary ?? "transparent"
    readonly property string _colorStyle: Config.value("appearance.colorStyle", {
        choices: ["neutral", "accent"]
    }) ?? "neutral"

    property string _current: ""
    property var _colors: ({})

    function _shellColors(text) {
        const document = Plugin.Toml.read(text);
        if (!document.ok) {
            Reporter.report("shellTheme", "invalidFile", {
                reason: document.reason
            });
            return null;
        }
        const invalid = (key, reason) => Reporter.report("shellTheme", "invalidRole", {
                key,
                reason
            });
        const roles = root._isTable(document.value.roles) ? document.value.roles : {};
        let valid = true;

        const colors = {};
        for (const role of root._roles) {
            const key = `roles.${role}`;
            const given = roles[role];
            if (given === undefined) {
                Reporter.report("shellTheme", "missingRole", {
                    key
                });
                valid = false;
                continue;
            }
            const color = root._isTable(given) ? given.color : given;
            const alpha = root._isTable(given) ? given.alpha : 1;
            if (typeof alpha !== "number" || !(alpha >= 0 && alpha <= 1)) {
                invalid(key, "Expected an alpha from 0 to 1.");
                valid = false;
                continue;
            }
            if (typeof color !== "string" || !/^#[0-9a-fA-F]{6}$/.test(color)) {
                invalid(key, "Expected a color as #rrggbb.");
                valid = false;
                continue;
            }
            const opacity = alpha < 1 ? Math.round(alpha * 255).toString(16).padStart(2, "0") : "";
            colors[role] = `#${opacity}${color.toLowerCase().slice(1)}`;
        }

        for (const role of Object.keys(roles)) {
            if (!root._roles.includes(role))
                Reporter.report("shellTheme", "unknownRole", {
                    key: `roles.${role}`
                });
        }
        return valid ? colors : null;
    }

    function _read() {
        Reporter.forget("shellTheme");
        const file = Files.read(`${Theming.output}/${root._shellFile}`);
        const colors = file.ok ? root._shellColors(file.text) : null;
        if (colors) {
            root._show(Theming.current, colors);
            return;
        }
        const text = Theming.defaultFile(root._shellFile);
        const defaultColors = text !== null ? root._shellColors(text) : null;
        root._show(defaultColors ? Theming.fallbackId : "", defaultColors ?? {});
    }

    function _show(id, colors) {
        root._current = id;
        if (JSON.stringify(colors) !== JSON.stringify(root._colors))
            root._colors = colors;
    }

    function _isTable(value) {
        return typeof value === "object" && value !== null && value.constructor !== Array;
    }

    Component.onCompleted: root._read()

    readonly property Connections _theming: Connections {
        target: Theming

        function onFilesChanged() {
            root._read();
        }
    }
}
