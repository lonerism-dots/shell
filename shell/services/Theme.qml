pragma Singleton

import QtQuick
import Quickshell
import Lonerism
import qs.services

// A theme of the person's hides a shipped one of the same id.
Singleton {
    id: root

    readonly property string current: backend.current
    // "light" or "dark".
    readonly property string scheme: backend.scheme
    // Each one { id, name, version, scheme }.
    readonly property var themes: backend.themes

    readonly property color surface: backend.colors.surface ?? "transparent"
    readonly property Content content: Content {}
    readonly property Backdrop backdrop: Backdrop {}
    // The rare color for the one thing that matters most in a place.
    readonly property Pair accent: Pair {
        fill: backend.colors.accent ?? "transparent"
        content: backend.colors.accentContent ?? "transparent"
    }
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

    function _problems(values) {
        const name = values.theme?.name;
        return root.themes.some(theme => theme.id === name) ? [] : [`[theme] name ${name} is no theme`];
    }

    Component.onCompleted: Config.addCheck(root._problems)

    readonly property ThemeBackend _backend: ThemeBackend {
        id: backend

        directories: [
            Config.directory + "/themes",
            Quickshell.shellDir + "/../default/themes"
        ]
        name: Config.values.theme?.name ?? ""
        fallbackName: Config.defaults.theme?.name ?? ""
        requiredRoles: root._roles

        onThemesChanged: Config.review()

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
