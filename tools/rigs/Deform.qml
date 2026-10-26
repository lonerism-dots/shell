pragma ComponentBehavior: Bound

import QtQuick
import qs.components.motion

// Moves at 2000 px/s for 300 ms and stops; prints the widest stretch, the
// narrowest squash and when it rests.
Window {
    id: root

    property real started: 0
    property real stopped: 0
    property real widest: 1
    property real narrowest: 1

    visible: true
    width: 1
    height: 1

    Deform {
        id: deform

        width: 100
        height: 100
    }

    FrameAnimation {
        running: root.started > 0
        onTriggered: {
            const along = deform._xx.value;
            if (root.stopped === 0) {
                root.widest = Math.max(root.widest, along);
                if (Date.now() - root.started >= 300) {
                    root.stopped = Date.now();
                    deform.velocity = Qt.point(0, 0);
                }
            } else {
                root.narrowest = Math.min(root.narrowest, along);
                if (deform._xx.settled && deform._xy.settled && deform._yy.settled) {
                    console.log(`widest ${root.widest.toFixed(4)} (target ${(1 + 2000 / 100 * Physics.stretch[Physics.Regular]).toFixed(4)}), narrowest ${root.narrowest.toFixed(4)}, rest ${Date.now() - root.stopped} ms after the stop`);
                    Qt.quit();
                }
            }
        }
    }

    Timer {
        running: true
        interval: 1
        onTriggered: {
            root.started = Date.now();
            deform.velocity = Qt.point(2000, 0);
        }
    }
}
