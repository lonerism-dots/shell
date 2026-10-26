pragma Singleton

import QtQuick
import Quickshell
import Lonerism

// The person's config.toml over default/config.toml.
Singleton {
    id: root

    // The person's lonerism directory, such as ~/.config/lonerism.
    readonly property string directory: String(Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/lonerism"
    readonly property var values: backend.values
    // default/config.toml alone.
    readonly property var defaults: backend.defaults

    property var _logged: ({})

    readonly property ConfigBackend _backend: ConfigBackend {
        id: backend

        defaultsPath: Quickshell.shellDir + "/../default/config.toml"
        alternatives: ({
            "corners.frame": 0.0,
            "corners.framePower": 0.0,
            "corners.elements": 0.0,
            "surface.opacity": 0.0
        })
        userPath: root.directory + "/config.toml"

        onProblemsChanged: {
            for (const problem of problems) {
                const place = problem.line > 0 ? `${problem.file}:${problem.line}` : problem.file;
                const message = problem.key ? `${place}: ${problem.key}: ${problem.reason}` : `${place}: ${problem.reason}`;
                if (root._logged[message])
                    continue;
                root._logged[message] = true;
                // #TODO (logs): report as a notification, once there are any.
                console.warn(`config: ${message}`);
            }
        }
    }
}
