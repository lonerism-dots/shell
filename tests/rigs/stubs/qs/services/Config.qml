pragma Singleton

import QtQuick
import Rigs

// Gives the value a rig set for a key and nothing for any other, so each
// reader takes its own fallback. It checks no rules: tests/check-config.sh
// covers them, and a rig sets only values that fit.
QtObject {
    id: root

    // By full key, such as "appearance.scale".
    property var values: ({})

    readonly property list<string> _scales: ["0.5", "1", "1.5", "2"]
    readonly property list<string> _corners: ["auto", "round", "0", "8"]

    function value(key, rules) {
        return root.values[key];
    }

    function set(key, value) {
        const next = Object.assign({}, root.values);
        next[key] = value;
        root.values = next;
    }

    function reset() {
        root.values = {};
    }

    readonly property list<Control> controls: [
        Control {
            kind: Control.Choice
            name: "Scale"
            choices: root._scales
            value: root._scales.indexOf(String(root.values["appearance.scale"] ?? 1))
            onActivated: index => root.set("appearance.scale", Number(root._scales[index]))
        },
        Control {
            kind: Control.Choice
            name: "Corners"
            choices: root._corners
            value: root._corners.indexOf(String(root.values["appearance.elementCorners"] ?? "auto"))
            onActivated: index => {
                const choice = root._corners[index];
                root.set("appearance.elementCorners", Number.isNaN(Number(choice)) ? choice : Number(choice));
            }
        }
    ]
}
