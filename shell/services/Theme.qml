pragma Singleton

import QtQuick
import Quickshell
import Lonerism
import qs.services

// The theme `[theme] name` in config.toml names, as color roles. A theme in
// ~/.config/lonerism/themes hides a shipped one of the same id. Each problem
// with a theme is logged once.
Singleton {
    id: root

    // The id of the theme in force.
    readonly property string current: backend.current
    // "light" or "dark".
    readonly property string scheme: backend.scheme
    // Each one { id, name, version, scheme }.
    readonly property var themes: backend.themes

    // The fill of the shell's surface.
    readonly property color surface: backend.colors.surface ?? "transparent"
    // Text and icons, by emphasis.
    readonly property Content content: Content {}
    // Fills behind an element in each state.
    readonly property Backdrop backdrop: Backdrop {}
    // The rare color for the one thing that matters most in a place.
    readonly property Pair accent: Pair {
        fill: backend.colors.accent ?? "transparent"
        content: backend.colors.accentContent ?? "transparent"
    }
    // Failures and warnings that need attention.
    readonly property Pair critical: Pair {
        fill: backend.colors.critical ?? "transparent"
        content: backend.colors.criticalContent ?? "transparent"
    }

    component Content: QtObject {
        readonly property color primary: backend.colors.contentPrimary ?? "transparent"
        readonly property color secondary: backend.colors.contentSecondary ?? "transparent"
        readonly property color tertiary: backend.colors.contentTertiary ?? "transparent"
    }

    component Backdrop: QtObject {
        readonly property color hover: backend.colors.backdropHover ?? "transparent"
        readonly property color press: backend.colors.backdropPress ?? "transparent"
        readonly property color active: backend.colors.backdropActive ?? "transparent"
    }

    // A fill and the text and icons drawn on it.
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

    property var _logged: ({})

    readonly property ThemeBackend _backend: ThemeBackend {
        id: backend

        directories: [
            String(Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/lonerism/themes",
            Quickshell.shellDir + "/../default/themes"
        ]
        name: Config.values.theme?.name ?? ""
        fallbackName: Config.defaults.theme?.name ?? ""
        requiredRoles: root._roles

        onProblemsChanged: {
            for (const problem of problems) {
                const place = problem.line > 0 ? `${problem.file}:${problem.line}` : problem.file;
                const where = problem.key ? `${place}: ${problem.key}` : place;
                const message = where ? `${where}: ${problem.reason}` : problem.reason;
                if (root._logged[message])
                    continue;
                root._logged[message] = true;
                // #TODO (logs): report as a notification, once there are any.
                console.warn(`theme: ${message}`);
            }
        }
    }
}
