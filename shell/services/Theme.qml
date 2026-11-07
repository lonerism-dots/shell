pragma Singleton

import QtQuick
import Quickshell
import Lonerism
import qs.services

// A theme of the person's hides a shipped one of the same id.
Singleton {
    id: root

    readonly property string current: root._current
    // "light" or "dark".
    readonly property string scheme: root._scheme
    // Each one { id, name, version, scheme, author, description }; the last two
    // are empty when the manifest does not give them.
    readonly property var themes: root._themes

    // The contrast in force: "standard", "more" or "most".
    readonly property string contrast: root._contrastSetting !== "auto" ? root._contrastSetting : root._systemHighContrast ? "more" : "standard"

    readonly property color surface: root._surface
    readonly property Content content: Content {}
    readonly property Backdrop backdrop: Backdrop {}
    // The rare color for the one thing that matters most in a place.
    readonly property Pair accent: Pair {
        fill: root._colors.accent ?? "transparent"
        content: root._colors.accentContent ?? "transparent"
    }
    readonly property Pair critical: Pair {
        fill: root._colors.critical ?? "transparent"
        content: root._colors.criticalContent ?? "transparent"
    }

    component Content: QtObject {
        // For marks and icons, not text: an accent may contrast little with the
        // surface.
        readonly property color active: root._colorStyle === "accent" && root.contrast !== "most" ? (root._colors.accent ?? "transparent") : root._primary
        readonly property color primary: root._primary
        readonly property color secondary: root.contrast === "standard" ? (root._colors.contentSecondary ?? "transparent") : root._primary
        readonly property color tertiary: root.contrast === "standard" ? (root._colors.contentTertiary ?? "transparent") : Qt.alpha(root._primary, root._strongTertiaryAlpha)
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

    readonly property list<string> _roles: [
        "surface",
        "contentPrimary",
        "contentSecondary",
        "contentTertiary",
        "backdropHover",
        "backdropPress",
        "backdropActive",
        "accent",
        "accentContent",
        "critical",
        "criticalContent"
    ]

    // The newest schema of a theme's files this shell reads. It rises only with
    // a change older shells cannot read; see CONTRIBUTING.md.
    readonly property int _schemaVersion: 1
    readonly property list<string> _directories: [
        Config.directory + "/themes",
        Quickshell.shellDir + "/../default/lonerism/themes"
    ]
    // Any name passes until the themes are read. A theme with an invalid
    // manifest is still known, so that it does not lose the theme in force.
    readonly property string _name: Config.value("appearance.theme", {
        check: name => root._known.length === 0 || root._known.includes(name),
        allowed: "the name of an installed theme"
    }) ?? ""
    readonly property string _contrastSetting: Config.value("accessibility.contrast", {
        choices: ["auto", "standard", "more", "most"]
    }) ?? "auto"
    // Qt tells this from version 6.10; before it the system asks for nothing.
    readonly property bool _systemHighContrast: Application.styleHints.accessibility?.contrastPreference === Qt.HighContrast
    readonly property real _moreSurfaceAlpha: 0.95
    readonly property real _strongTertiaryAlpha: 0.7
    // The one place colors are not the theme's: "most" puts readability first.
    readonly property color _mostTextOnDark: "#ffffff"
    readonly property color _mostTextOnLight: "#000000"
    readonly property color _primary: root.contrast === "most" ? (root._scheme === "dark" ? root._mostTextOnDark : root._mostTextOnLight) : (root._colors.contentPrimary ?? "transparent")
    readonly property color _themeSurface: root._colors.surface ?? "transparent"
    readonly property color _surface: root.contrast === "most" ? Qt.alpha(root._themeSurface, 1) : root.contrast === "more" ? Qt.alpha(root._themeSurface, Math.max(root._themeSurface.a, root._moreSurfaceAlpha)) : root._themeSurface
    readonly property string _colorStyle: Config.value("appearance.colorStyle", {
        choices: ["neutral", "accent"]
    }) ?? "neutral"
    readonly property string _fallbackName: Config.defaults.appearance?.theme ?? ""

    property string _loadedName: ""
    property var _themes: []
    // The ids of every directory with a manifest, valid or not.
    property var _known: []
    property string _current: ""
    property string _scheme: ""
    // Each role's tone as "#rrggbb" or "#aarrggbb", as Qt reads a color.
    property var _colors: ({})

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
        if (manifest.scheme !== "light" && manifest.scheme !== "dark")
            return invalid("it needs a scheme, light or dark");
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

    // Each role's color from the colors.toml at `path`, or null after reporting
    // why they cannot be used.
    // #TODO: Warn when a role and its on-role, such as primary and onPrimary,
    // contrast less than 4.5:1.
    function _roleColors(path) {
        const file = Files.read(path);
        if (!file.ok) {
            Reporter.report("theme", "invalidColors", {
                file: path,
                reason: "it cannot be read"
            });
            return null;
        }
        const document = Toml.read(file.text);
        if (!document.ok) {
            Reporter.report("theme", "invalidColors", {
                file: path,
                reason: `line ${document.errorLine}: ${document.reason}`
            });
            return null;
        }
        const invalid = (key, reason) => Reporter.report("theme", "invalidRole", {
                file: path,
                line: document.lines[key],
                key,
                reason
            });
        const palette = root._isTable(document.value.palette) ? document.value.palette : {};
        const roles = root._isTable(document.value.roles) ? document.value.roles : {};
        let valid = true;

        for (const tone of Object.keys(palette)) {
            if (typeof palette[tone] !== "string" || !/^#[0-9a-fA-F]{6}$/.test(palette[tone])) {
                invalid(`palette.${tone}`, "Expected a tone as #rrggbb.");
                valid = false;
            }
        }

        const colors = {};
        for (const role of root._roles) {
            const key = `roles.${role}`;
            const given = roles[role];
            if (given === undefined) {
                Reporter.report("theme", "missingRole", {
                    file: path,
                    key
                });
                valid = false;
                continue;
            }
            const tone = root._isTable(given) ? given.tone : given;
            const alpha = root._isTable(given) ? given.alpha : 1;
            if (typeof alpha !== "number" || !(alpha >= 0 && alpha <= 1)) {
                invalid(key, "Expected an alpha from 0 to 1.");
                valid = false;
                continue;
            }
            if (typeof tone !== "string" || !Object.keys(palette).includes(tone)) {
                invalid(key, `No tone named ${tone} in the palette.`);
                valid = false;
                continue;
            }
            const opacity = alpha < 1 ? Math.round(alpha * 255).toString(16).padStart(2, "0") : "";
            colors[role] = `#${opacity}${String(palette[tone]).toLowerCase().slice(1)}`;
        }

        for (const role of Object.keys(roles)) {
            if (!root._roles.includes(role))
                Reporter.report("theme", "unknownRole", {
                    file: path,
                    line: document.lines[`roles.${role}`],
                    key: `roles.${role}`
                });
        }
        return valid ? colors : null;
    }

    function _load() {
        Reporter.forget("theme");

        // Each theme's directory, its scheme and why its manifest is not valid,
        // by id; an earlier directory hides a theme of the same id in a later
        // one.
        const places = {};
        const themes = [];
        for (const directory of root._directories) {
            for (const id of Files.directories(directory)) {
                if (places[id])
                    continue;
                const place = `${directory}/${id}`;
                const path = `${place}/manifest.json`;
                const file = Files.read(path);
                if (file.missing)
                    continue;
                const read = file.ok ? root._manifest(file.text) : {
                    reason: "it cannot be read"
                };
                places[id] = {
                    place,
                    scheme: read.fields?.scheme ?? "",
                    reason: read.reason ?? ""
                };
                if (!read.fields)
                    continue;
                const manifest = read.fields;
                themes.push({
                    id,
                    name: manifest.name,
                    version: manifest.version,
                    scheme: manifest.scheme,
                    author: manifest.author ?? "",
                    description: manifest.description ?? ""
                });
            }
        }
        if (JSON.stringify(themes) !== JSON.stringify(root._themes))
            root._themes = themes;
        const known = Object.keys(places);
        if (JSON.stringify(known) !== JSON.stringify(root._known))
            root._known = known;

        const name = root._name;
        root._loadedName = name;
        const fallback = root._fallbackName;
        const paths = [...root._directories];
        for (const id of known)
            paths.push(places[id].place);
        for (const id of [name, fallback]) {
            if (places[id])
                paths.push(`${places[id].place}/manifest.json`, `${places[id].place}/colors.toml`);
        }
        watcher.paths = paths;

        const asked = new Set();
        const apply = id => {
            if (!places[id])
                return false;
            asked.add(id);
            if (places[id].reason) {
                Reporter.report("theme", "invalidManifest", {
                    file: `${places[id].place}/manifest.json`,
                    reason: places[id].reason
                });
                return false;
            }
            const colors = root._roleColors(`${places[id].place}/colors.toml`);
            if (!colors)
                return false;
            root._current = id;
            root._scheme = places[id].scheme;
            if (JSON.stringify(colors) !== JSON.stringify(root._colors))
                root._colors = colors;
            return true;
        };
        // A theme that breaks leaves the one in force, the fallback only at the
        // start.
        if (!apply(name) && !root._current && fallback !== name)
            apply(fallback);
        // A theme nobody asked for is only left out of the list.
        for (const id of known) {
            if (places[id].reason && !asked.has(id))
                Reporter.log("theme", "skippedManifest", {
                    file: `${places[id].place}/manifest.json`,
                    reason: places[id].reason
                });
        }
    }

    // The name also signals as the singleton is created, before the load that
    // already reads it.
    function _followName() {
        if (root._name !== root._loadedName)
            root._load();
    }

    // Not at once: the load changes what the binding on the name reads, while
    // that binding is still being written.
    on_NameChanged: Qt.callLater(root._followName)
    Component.onCompleted: root._load()

    readonly property FileWatcher _watcher: FileWatcher {
        id: watcher

        compareContent: true

        onChanged: root._load()
    }
}
