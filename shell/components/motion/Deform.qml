import QtQuick
import qs.components.motion

// Stretches along `velocity` and shrinks across it about the center, by its
// speed in its own length along the motion a second.
Item {
    id: root

    // In px/s.
    property point velocity: Qt.point(0, 0)
    property int strength: Physics.Regular

    readonly property real _speed: Math.hypot(root.velocity.x, root.velocity.y)
    readonly property real _cos: root._speed > 0 ? root.velocity.x / root._speed : 1
    readonly property real _sin: root._speed > 0 ? root.velocity.y / root._speed : 0
    readonly property real _length: Math.abs(root._cos) * root.width + Math.abs(root._sin) * root.height
    readonly property real _stretch: root._length > 0 ? 1 + Math.min(root._speed / root._length * Physics.stretch[root.strength], Physics.deformMaxStretch) : 1

    // The three parts of a symmetric 2×2 matrix.
    readonly property Spring _xx: Spring {
        spec: Physics.deform
        target: root._stretch * root._cos * root._cos + root._sin * root._sin / root._stretch
    }
    readonly property Spring _xy: Spring {
        spec: Physics.deform
        target: (root._stretch - 1 / root._stretch) * root._cos * root._sin
    }
    readonly property Spring _yy: Spring {
        spec: Physics.deform
        target: root._stretch * root._sin * root._sin + root._cos * root._cos / root._stretch
    }

    // In the item's coordinates, about its center.
    readonly property matrix4x4 matrix: Qt.matrix4x4(
        root._xx.value, root._xy.value, 0, root.width / 2 - root._xx.value * root.width / 2 - root._xy.value * root.height / 2,
        root._xy.value, root._yy.value, 0, root.height / 2 - root._xy.value * root.width / 2 - root._yy.value * root.height / 2,
        0, 0, 1, 0,
        0, 0, 0, 1)

    transform: Matrix4x4 {
        matrix: root.matrix
    }

    Component.onCompleted: {
        root._xx.jump();
        root._xy.jump();
        root._yy.jump();
    }
}
