import QtQuick
import qs.components.motion

// Moves at 2000 px/s for 300 ms and stops at once; prints the largest scale
// while moving and when the item comes back to rest.
Window {
    id: root

    property real started: 0
    property real stopped: 0
    property real largest: 1

    visible: true
    width: 1
    height: 1

    Swell {
        id: swell

        width: 100
        height: 100
    }

    FrameAnimation {
        running: root.started > 0
        onTriggered: {
            if (root.stopped === 0) {
                root.largest = Math.max(root.largest, swell.scale);
                if (Date.now() - root.started >= 300) {
                    root.stopped = Date.now();
                    swell.speed = 0;
                }
            } else if (swell._scale.settled) {
                console.log(`largest ${root.largest.toFixed(4)} (target ${(1 + Math.min(2000 * Physics.swellPerSpeed, Physics.swellMax)).toFixed(4)}), rest ${Date.now() - root.stopped} ms after the stop`);
                Qt.quit();
            }
        }
    }

    Timer {
        running: true
        interval: 1
        onTriggered: {
            root.started = Date.now();
            swell.speed = 2000;
        }
    }
}
