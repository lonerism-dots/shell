pragma Singleton

import QtQuick

// Hyprland's defaults: decoration:rounding 0, rounding_power 2.
QtObject {
    readonly property int windowRadius: 0
    readonly property real windowRoundingPower: 2
}
