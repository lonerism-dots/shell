pragma ComponentBehavior: Bound

import QtQuick
import qs.components.motion

// Throws a value at 3 units/s freely at each Strength, where it should come to
// rest 3 / its Physics.friction away, and at Regular against a stop at 0.1.
Window {
    id: root

    property int done: 0

    visible: true
    width: 1
    height: 1

    Repeater {
        model: [
            { strength: Physics.Subtle, maximum: Infinity },
            { strength: Physics.Regular, maximum: Infinity },
            { strength: Physics.Strong, maximum: Infinity },
            { strength: Physics.Regular, maximum: 0.1 }
        ]

        delegate: Item {
            id: run

            required property var modelData

            property real started: 0
            property real peak: 0

            Inertial {
                id: inertial

                strength: run.modelData.strength
                maximum: run.modelData.maximum

                onValueChanged: run.peak = Math.max(run.peak, value)
                onSettledChanged: {
                    if (!settled || run.started === 0)
                        return;
                    console.log(`strength ${run.modelData.strength}, maximum ${run.modelData.maximum}: peak ${run.peak.toFixed(4)}, rest ${inertial.value.toFixed(4)} (free ${(3 / Physics.friction[run.modelData.strength]).toFixed(4)}) at ${Date.now() - run.started} ms`);
                    if (++root.done === 4)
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
