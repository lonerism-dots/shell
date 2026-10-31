pragma Singleton

import QtQuick
import Quickshell
import Lonerism

// The person's config.toml over default/config.toml.
Singleton {
    id: root

    // The person's lonerism directory, such as ~/.config/lonerism.
    readonly property string directory: String(Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/lonerism"
    // What the person's file asks for, once every key in it is known and of
    // its type.
    readonly property var proposed: backend.values
    // The last proposed values every check passed: what the shell runs on.
    readonly property var values: root._values
    // default/config.toml alone.
    readonly property var defaults: backend.defaults

    property var _values: ({})
    property var _checks: []
    property var _logged: ({})

    // `check` takes values and returns the problems it finds in them, each a
    // line for the log.
    function addCheck(check) {
        root._checks.push(check);
        // Not at once: a check is added while something reads the values.
        Qt.callLater(root.review);
    }

    function _problemsIn(values) {
        const problems = [];
        for (const check of root._checks)
            problems.push(...check(values));
        return problems;
    }

    // #FIXME: one invalid value rejects the whole file, so the other keys do not
    // take effect; only the invalid key should keep its last good value.
    // Runs the checks again, for one that reads more than the values.
    function review() {
        const problems = root._problemsIn(root.proposed);
        if (problems.length === 0) {
            root._values = root.proposed;
            return;
        }
        for (const problem of problems)
            root._log(problem);
        // A check added after the values were taken may fail them; then the
        // defaults hold, as at a first start with an error.
        if (root._problemsIn(root._values).length > 0)
            root._values = root.defaults;
    }

    function _log(message) {
        if (root._logged[message])
            return;
        root._logged[message] = true;
        // #TODO (logs): a reporter, once there are notifications, and a smart
        // answer to errors.
        console.warn(`config: ${message}`);
    }

    onProposedChanged: root.review()
    Component.onCompleted: root.review()

    readonly property ConfigBackend _backend: ConfigBackend {
        id: backend

        defaultsPath: Quickshell.shellDir + "/../default/config.toml"
        alternatives: ({
            "corners.elements": 0.0,
            "surface.opacity": 0.0
        })
        userPath: root.directory + "/config.toml"

        onProblemsChanged: {
            for (const problem of problems) {
                const place = problem.line > 0 ? `${problem.file}:${problem.line}` : problem.file;
                root._log(problem.key ? `${place}: ${problem.key}: ${problem.reason}` : `${place}: ${problem.reason}`);
            }
        }
    }
}
