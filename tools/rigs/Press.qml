import QtQuick
import qs.components.motion

// Hovers, then presses, then lets go; prints the scale each state comes to
// rest at and how long it takes.
Window {
    id: root

    property int stage: 0
    property real changed: 0

    readonly property var _states: [[true, false, "hovered"], [true, true, "pressed"], [false, false, "released"]]

    function next() {
        const state = root._states[root.stage];
        press.hovered = state[0];
        press.pressed = state[1];
        root.changed = Date.now();
    }

    visible: true
    width: 1
    height: 1

    Press {
        id: press

        width: 100
        height: 100
    }

    FrameAnimation {
        running: root.changed > 0
        onTriggered: {
            if (!press._scale.settled)
                return;
            console.log(`${root._states[root.stage][2]}: ${press.scale.toFixed(4)} (target ${press._scale.target.toFixed(4)}), rest at ${Date.now() - root.changed} ms`);
            root.stage += 1;
            if (root.stage === root._states.length)
                Qt.quit();
            else
                root.next();
        }
    }

    Timer {
        running: true
        interval: 1
        onTriggered: root.next()
    }
}
