pragma ComponentBehavior: Bound

import QtQuick
import qs.components.motion

// Runs every spring token from 0 to 1 and prints its overshoot, the time it
// reaches 95 % and the time it comes to rest.
Window {
    id: root

    readonly property var tokens: ["fastSpatial", "defaultSpatial", "slowSpatial", "fastEffects", "defaultEffects", "slowEffects", "trail", "growth"]
    property int done: 0

    visible: true
    width: 1
    height: 1

    Repeater {
        model: root.tokens

        delegate: Item {
            id: run

            required property string modelData

            property real started: 0
            property real peak: 0
            property real reached: -1

            Spring {
                id: spring

                spec: Physics[run.modelData]

                onValueChanged: {
                    const elapsed = Date.now() - run.started;
                    run.peak = Math.max(run.peak, value);
                    if (run.reached < 0 && value >= 0.95)
                        run.reached = elapsed;
                }
                onSettledChanged: {
                    if (!settled || run.started === 0)
                        return;
                    console.log(`${run.modelData}: overshoot ${((run.peak - 1) * 100).toFixed(1)} %, 95 % at ${run.reached} ms, rest at ${Date.now() - run.started} ms`);
                    if (++root.done === root.tokens.length)
                        Qt.quit();
                }
            }

            Timer {
                running: true
                interval: 1
                onTriggered: {
                    run.started = Date.now();
                    spring.target = 1;
                }
            }
        }
    }
}
