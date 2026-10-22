import QtQuick
import qs.components.motion
import qs.services

// Carries `value` at the velocity it was thrown with and slows it by the
// Physics.friction of `strength`. A value that reaches `minimum` or
// `maximum`, or is thrown from beyond one, goes on along `stopSpec` toward
// that stop, with the velocity it has there.
QtObject {
    id: root

    property int strength: Physics.Regular
    property real minimum: -Infinity
    property real maximum: Infinity
    property var stopSpec: Physics.defaultSpatial
    property real restDistance: Physics.restDistance

    readonly property real value: root._stopped ? root._stop.value : root._value
    // Units of the value per second.
    readonly property real velocity: root._stopped ? root._stop.velocity : root._velocity
    readonly property bool settled: root._stopped ? root._stop.settled : root._velocity === 0

    property real _value: 0
    property real _velocity: 0
    property bool _stopped: false

    function fling(speed) {
        const from = root.value;
        root._stopped = false;
        root._value = from;
        root._velocity = speed;
        if (from < root.minimum || from > root.maximum)
            root._hitStop();
    }

    // At once, without motion; also where a dragged value stands.
    function jump(to) {
        root._stopped = false;
        root._value = to;
        root._velocity = 0;
    }

    function _hitStop() {
        root._stop.target = root._value < root.minimum ? root.minimum : root.maximum;
        root._stop.launch(root._value, root._velocity);
        root._stopped = true;
    }

    readonly property real _friction: Physics.friction[root.strength]

    function _advance(seconds) {
        const decay = Math.exp(-root._friction * seconds);
        root._value += root._velocity / root._friction * (1 - decay);
        root._velocity *= decay;

        if (root._value < root.minimum || root._value > root.maximum) {
            root._hitStop();
            return;
        }

        // The distance the velocity would still carry the value.
        if (Math.abs(root._velocity) / root._friction < root.restDistance)
            root._velocity = 0;
    }

    readonly property Spring _stop: Spring {
        spec: root.stopSpec
        restDistance: root.restDistance
    }

    readonly property bool _moving: !root._stopped && root._velocity !== 0
    property bool _joined: false

    function _follow() {
        if (root._joined === root._moving)
            return;
        root._joined = root._moving;
        if (root._joined)
            FrameTicker.join();
        else
            FrameTicker.leave();
    }

    on_MovingChanged: root._follow()
    Component.onCompleted: root._follow()
    Component.onDestruction: {
        if (root._joined)
            FrameTicker.leave();
    }

    readonly property Connections _frames: Connections {
        target: FrameTicker
        enabled: root._joined

        function onTicked(seconds) {
            root._advance(seconds);
        }
    }
}
