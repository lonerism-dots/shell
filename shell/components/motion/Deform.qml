import QtQuick
import qs.components.motion

// Stretches along `velocity` and shrinks across it about the center.
Item {
    id: root

    // In px/s.
    property point velocity: Qt.point(0, 0)

    readonly property real _speed: Math.hypot(root.velocity.x, root.velocity.y)
    readonly property real _stretch: 1 + Math.min(root._speed * Physics.deformStretch, Physics.deformMaxStretch)
    readonly property real _cos: root._speed > 0 ? root.velocity.x / root._speed : 1
    readonly property real _sin: root._speed > 0 ? root.velocity.y / root._speed : 0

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

    transform: Matrix4x4 {
        readonly property real centerX: root.width / 2
        readonly property real centerY: root.height / 2

        matrix: Qt.matrix4x4(
            root._xx.value, root._xy.value, 0, centerX - root._xx.value * centerX - root._xy.value * centerY,
            root._xy.value, root._yy.value, 0, centerY - root._xy.value * centerX - root._yy.value * centerY,
            0, 0, 1, 0,
            0, 0, 0, 1)
    }

    Component.onCompleted: {
        root._xx.jump();
        root._xy.jump();
        root._yy.jump();
    }
}
