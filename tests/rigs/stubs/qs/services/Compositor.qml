pragma Singleton

import QtQuick
import Rigs

// Starts from Hyprland's defaults: decoration:rounding 0, rounding_power 2.
// -1 is unknown, as the backend gives it without a compositor.
QtObject {
    id: root

    readonly property int _startRadius: 0
    readonly property real _startPower: 2
    readonly property list<int> _radii: [-1, 0, 10, 20]
    readonly property list<real> _powers: [2, 3, 4]

    property int windowRadius: root._startRadius
    property real windowRoundingPower: root._startPower

    function reset() {
        root.windowRadius = root._startRadius;
        root.windowRoundingPower = root._startPower;
    }

    readonly property list<Control> controls: [
        Control {
            kind: Control.Choice
            name: "Window radius"
            choices: root._radii.map(radius => radius < 0 ? "unknown" : String(radius))
            value: root._radii.indexOf(root.windowRadius)
            onActivated: index => root.windowRadius = root._radii[index]
        },
        Control {
            kind: Control.Choice
            name: "Rounding"
            choices: root._powers.map(String)
            value: root._powers.indexOf(root.windowRoundingPower)
            onActivated: index => root.windowRoundingPower = root._powers[index]
        }
    ]
}
