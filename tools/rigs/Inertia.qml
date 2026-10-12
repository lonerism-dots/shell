pragma ComponentBehavior: Bound

import QtQuick
import qs.components.motion

// Throws a value at 3 units/s twice: freely, where it should come to rest
// 3 / Physics.friction away, and against a stop at 0.5.
Window {
    id: root

    property int done: 0

    visible: true
    width: 1
    height: 1

    Repeater {
        model: [Infinity, 0.5]

        delegate: Item {
            id: run

            required property real modelData

            property real started: 0
            property real peak: 0

            Inertial {
                id: inertial

                maximum: run.modelData

                onValueChanged: run.peak = Math.max(run.peak, value)
                onSettledChanged: {
                    if (!settled || run.started === 0)
                        return;
                    console.log(`maximum ${run.modelData}: peak ${run.peak.toFixed(4)}, rest ${inertial.value.toFixed(4)} at ${Date.now() - run.started} ms`);
                    if (++root.done === 2)
                        Qt.quit();
                }
            }

            Timer {
                running: true
                interval: 1
                onTriggered: {
                    run.started = Date.now();
                    inertial.fling(3);
                }
            }
        }
    }
}
