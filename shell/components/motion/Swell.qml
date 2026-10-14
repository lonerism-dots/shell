import QtQuick
import qs.components.motion

// Grows about the center with `speed`, back to its size at rest.
Item {
    id: root

    // In px/s, of either sign.
    property real speed: 0

    readonly property Spring _scale: Spring {
        spec: Physics.swell
        target: 1 + Math.min(Math.abs(root.speed) * Physics.swellPerSpeed, Physics.swellMax)
    }

    scale: root._scale.value

    Component.onCompleted: root._scale.jump()
}
