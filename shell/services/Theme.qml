pragma Singleton

import QtQuick
import Quickshell
import Lonerism
import qs.services

// The theme `[theme] name` in config.toml names, as Material 3 color roles. A
// theme in ~/.config/lonerism/themes hides a shipped one of the same id. Each
// problem with a theme is logged once.
Singleton {
    id: root

    // The id of the theme in force.
    readonly property string current: backend.current
    // "light" or "dark".
    readonly property string scheme: backend.scheme
    // Each one { id, name, version, scheme }.
    readonly property var themes: backend.themes

    readonly property color primary: backend.colors.primary ?? "transparent"
    readonly property color primaryContainer: backend.colors.primaryContainer ?? "transparent"
    readonly property color secondary: backend.colors.secondary ?? "transparent"
    readonly property color secondaryContainer: backend.colors.secondaryContainer ?? "transparent"
    readonly property color tertiary: backend.colors.tertiary ?? "transparent"
    readonly property color tertiaryContainer: backend.colors.tertiaryContainer ?? "transparent"
    readonly property color error: backend.colors.error ?? "transparent"
    readonly property color errorContainer: backend.colors.errorContainer ?? "transparent"
    readonly property color surface: backend.colors.surface ?? "transparent"
    readonly property color surfaceDim: backend.colors.surfaceDim ?? "transparent"
    readonly property color surfaceBright: backend.colors.surfaceBright ?? "transparent"
    readonly property color surfaceContainerLowest: backend.colors.surfaceContainerLowest ?? "transparent"
    readonly property color surfaceContainerLow: backend.colors.surfaceContainerLow ?? "transparent"
    readonly property color surfaceContainer: backend.colors.surfaceContainer ?? "transparent"
    readonly property color surfaceContainerHigh: backend.colors.surfaceContainerHigh ?? "transparent"
    readonly property color surfaceContainerHighest: backend.colors.surfaceContainerHighest ?? "transparent"
    readonly property color surfaceVariant: backend.colors.surfaceVariant ?? "transparent"
    readonly property color inverseSurface: backend.colors.inverseSurface ?? "transparent"
    readonly property color inverseOnSurface: backend.colors.inverseOnSurface ?? "transparent"
    readonly property color inversePrimary: backend.colors.inversePrimary ?? "transparent"
    readonly property color outline: backend.colors.outline ?? "transparent"
    readonly property color outlineVariant: backend.colors.outlineVariant ?? "transparent"
    readonly property color scrim: backend.colors.scrim ?? "transparent"
    readonly property color shadow: backend.colors.shadow ?? "transparent"

    // The roles Material 3 names on<Role>, as on.<role>: QML takes a property
    // named on<Capital> for a signal handler.
    readonly property OnRoles on: OnRoles {}

    component OnRoles: QtObject {
        readonly property color primary: backend.colors.onPrimary ?? "transparent"
        readonly property color primaryContainer: backend.colors.onPrimaryContainer ?? "transparent"
        readonly property color secondary: backend.colors.onSecondary ?? "transparent"
        readonly property color secondaryContainer: backend.colors.onSecondaryContainer ?? "transparent"
        readonly property color tertiary: backend.colors.onTertiary ?? "transparent"
        readonly property color tertiaryContainer: backend.colors.onTertiaryContainer ?? "transparent"
        readonly property color error: backend.colors.onError ?? "transparent"
        readonly property color errorContainer: backend.colors.onErrorContainer ?? "transparent"
        readonly property color surface: backend.colors.onSurface ?? "transparent"
        readonly property color surfaceVariant: backend.colors.onSurfaceVariant ?? "transparent"
    }

    readonly property list<string> _roles: [
        "primary",
        "onPrimary",
        "primaryContainer",
        "onPrimaryContainer",
        "secondary",
        "onSecondary",
        "secondaryContainer",
        "onSecondaryContainer",
        "tertiary",
        "onTertiary",
        "tertiaryContainer",
        "onTertiaryContainer",
        "error",
        "onError",
        "errorContainer",
        "onErrorContainer",
        "surface",
        "surfaceDim",
        "surfaceBright",
        "surfaceContainerLowest",
        "surfaceContainerLow",
        "surfaceContainer",
        "surfaceContainerHigh",
        "surfaceContainerHighest",
        "surfaceVariant",
        "onSurface",
        "onSurfaceVariant",
        "inverseSurface",
        "inverseOnSurface",
        "inversePrimary",
        "outline",
        "outlineVariant",
        "scrim",
        "shadow"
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
                console.warn(`theme: ${message}`);
            }
        }
    }
}
