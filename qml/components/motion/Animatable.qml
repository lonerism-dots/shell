import QtQuick
import qs.components.motion
import "Spring.js" as Spring

// A new `to` keeps the velocity.
QtObject {
    id: root

    property real to: 0
    property var spring: Motion.smooth
    property real restDistance: Motion.restDistance

    readonly property real value: root.spring ? root._value : root.to
    // Units of the value per second.
    readonly property real velocity: root._velocity
    readonly property bool settled: root._value === root.to && root._velocity === 0

    // Without a spring, the value at the previous frame.
    property real _value: 0
    property real _velocity: 0
    property bool _launched: false

    function snap() {
        root._value = root.to;
        root._velocity = 0;
    }

    function launch(from, velocity) {
        root._launched = true;
        root._value = from;
        root._velocity = velocity;
    }

    function _advance(seconds) {
        if (!root.spring) {
            root._velocity = seconds > 0 ? (root.to - root._value) / seconds : 0;
            root._value = root.to;
            return;
        }
        const next = Spring.step(root._value, root._velocity, root.to, root.spring, seconds);
        if (Spring.resting(next.value, next.velocity, root.to, root.spring, root.restDistance)) {
            root.snap();
            return;
        }
        root._value = next.value;
        root._velocity = next.velocity;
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
    // The order of onCompleted handlers is undefined, so a launch from the
    // owner's may come first.
    Component.onCompleted: {
        if (!root._launched)
            root.snap();
        root._follow();
    }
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
