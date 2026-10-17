import QtQuick
import qs.components.motion

// Shrinks about the center by pressStep while the pointer is over it, and by
// as much again while it is pressed.
Item {
    id: root

    property bool hovered: false
    property bool pressed: false

    readonly property Spring _scale: Spring {
        spec: Physics.press
        target: 1 - Physics.pressStep * ((root.hovered ? 1 : 0) + (root.pressed ? 1 : 0))
    }

    scale: root._scale.value

    Component.onCompleted: root._scale.jump()
}
