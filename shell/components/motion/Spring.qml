import QtQuick
import qs.components.motion
import qs.services

// Moves `value` toward `target` along the spring `spec`. Each frame solves the
// spring exactly from where the value stands, so the path does not depend on
// the frame rate, and a new target keeps the current velocity.
QtObject {
    id: root

    property real target: 0
    property var spec: Physics.defaultSpatial
    property real restDistance: Physics.restDistance

    readonly property real value: root._value
    // Units of the value per second.
    readonly property real velocity: root._velocity
    readonly property bool settled: root._value === root.target && root._velocity === 0

    property real _value: 0
    property real _velocity: 0

    // Sets off from `from` at `speed` toward the current target.
    function launch(from, speed) {
        root._value = from;
        root._velocity = speed;
    }

    // At the target at once, without motion; the target keeps its binding.
    function jump() {
        root._value = root.target;
        root._velocity = 0;
    }

    function _advance(seconds) {
        const frequency = Math.sqrt(root.spec.stiffness);
        const ratio = root.spec.dampingRatio;
        const offset = root._value - root.target;
        const speed = root._velocity;
        let next;
        let nextSpeed;

        if (ratio < 1) {
            const swing = frequency * Math.sqrt(1 - ratio * ratio);
            const decay = Math.exp(-ratio * frequency * seconds);
            const sine = (speed + ratio * frequency * offset) / swing;
            const cos = Math.cos(swing * seconds);
            const sin = Math.sin(swing * seconds);
            next = decay * (offset * cos + sine * sin);
            nextSpeed = -ratio * frequency * next + decay * swing * (sine * cos - offset * sin);
        } else if (ratio === 1) {
            const decay = Math.exp(-frequency * seconds);
            const slope = speed + frequency * offset;
            next = decay * (offset + slope * seconds);
            nextSpeed = decay * (slope - frequency * (offset + slope * seconds));
        } else {
            const spread = frequency * Math.sqrt(ratio * ratio - 1);
            const fast = -ratio * frequency - spread;
            const slow = -ratio * frequency + spread;
            const fastShare = (speed - slow * offset) / (fast - slow);
            const slowShare = offset - fastShare;
            const fastTerm = fastShare * Math.exp(fast * seconds);
            const slowTerm = slowShare * Math.exp(slow * seconds);
            next = fastTerm + slowTerm;
            nextSpeed = fast * fastTerm + slow * slowTerm;
        }

        // The speed is compared as the distance it would carry the value over
        // one radian of the spring's swing.
        if (Math.abs(next) < root.restDistance
                && Math.abs(nextSpeed) / frequency < root.restDistance) {
            root._value = root.target;
            root._velocity = 0;
            return;
        }

        root._value = root.target + next;
        root._velocity = nextSpeed;
    }

    property bool _joined: false

    function _follow() {
        if (root._joined === !root.settled)
            return;
        root._joined = !root.settled;
        if (root._joined)
            FrameTicker.join();
        else
            FrameTicker.leave();
    }

    onSettledChanged: root._follow()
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
