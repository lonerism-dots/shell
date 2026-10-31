pragma ComponentBehavior: Bound

import QtQuick
import qs.components.motion

// Runs every spring of Motion from 0 to 1 and prints its overshoot against
// e^(-πζ / √(1 - ζ²)) for the damping ratio ζ = 1 - bounce, and the time it
// reaches 95 % and comes to rest against its duration.
Window {
    id: root

    readonly property var springs: ["interactive", "quick", "smooth", "snappy", "bouncy"]
    property int done: 0

    visible: true
    width: 1
    height: 1

    function expectedOvershoot(spring) {
        const ratio = 1 - spring.bounce;
        return ratio < 1 ? Math.exp(-Math.PI * ratio / Math.sqrt(1 - ratio * ratio)) : 0;
    }

    Repeater {
        model: root.springs

        delegate: Item {
            id: run

            required property string modelData

            readonly property var spring: Motion[run.modelData]
            property real started: 0
            property real peak: 0
            property real reached: -1

            Animatable {
                id: animatable

                spring: run.spring

                onValueChanged: {
                    const elapsed = Date.now() - run.started;
                    run.peak = Math.max(run.peak, value);
                    if (run.reached < 0 && value >= 0.95)
                        run.reached = elapsed;
                }
                onSettledChanged: {
                    if (!settled || run.started === 0)
                        return;
                    console.log(`${run.modelData}: overshoot ${((run.peak - 1) * 100).toFixed(1)} % (expected ${(root.expectedOvershoot(run.spring) * 100).toFixed(1)} %), 95 % at ${run.reached} ms, rest at ${Date.now() - run.started} ms (duration ${run.spring.duration * 1000} ms)`);
                    if (++root.done === root.springs.length)
                        Qt.quit();
                }
            }

            Timer {
                running: true
                interval: 1
                onTriggered: {
                    run.started = Date.now();
                    animatable.to = 1;
                }
            }
        }
    }
}
