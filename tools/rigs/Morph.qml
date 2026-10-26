pragma ComponentBehavior: Bound

import QtQuick
import qs.components.motion
import qs.components

// Prints a 300 px travel's overshoot, stretch and frames between its colors,
// how far a springless shape strays from its value, and the stretch of a shape
// growing from its edge. On screen: drag the right circle, 0 to 3 for blend.
Window {
    id: root

    readonly property bool onScreen: Qt.platform.pluginName !== "offscreen"
    readonly property var steps: ["None", "Subtle", "Regular", "Strong"]
    property int step: Motion.Regular
    property real started: 0
    property real peakX: 0
    property real peakSpeed: 0
    property real widest: 1
    property real growingStretch: 0
    property real stray: 0
    property int colorSteps: 0
    property real followerWidest: 1
    property int reported: 0

    visible: true
    width: 600
    height: 450
    color: "#202020"

    function report() {
        if (++root.reported < 3)
            return;
        const asked = 1 + Math.min(root.peakSpeed / traveller.width * Motion.stretch[Motion.Regular], Motion.maxStretch);
        console.log(`travel: overshoot ${(root.peakX - 340).toFixed(2)} px, widest ${root.widest.toFixed(4)} (top speed asks ${asked.toFixed(4)}), ${root.colorSteps} frames between the colors, rest at ${Date.now() - root.started} ms`);
        console.log(`springless: strays ${root.stray.toFixed(4)} px from its value, widest ${root.followerWidest.toFixed(4)}`);
        console.log(`growth: largest stretch off 1: ${root.growingStretch.toFixed(4)}, drawn on its own: ${grower.children[0].visible}`);
        if (!root.onScreen)
            Qt.quit();
    }

    Text {
        x: 40
        y: 12
        color: "#e0e0e0"
        text: `blend ${root.steps[root.step]} (0–3); drag the right circle`
    }

    Morph {
        id: bar

        to: Qt.rect(40, 40, 520, 60)
        radius: 30
        blend: root.step
        color: "#e0e0e0"

        Morph {
            id: grower

            to: Qt.rect(230, 60, 60, 0)
            transformOrigin: Item.Top
            spring: Motion.snappy
            radius: 30
            blend: root.step

            onHeightChanged: {
                for (const value of [grower._matrix[0] - 1, grower._matrix[1], grower._matrix[2] - 1])
                    root.growingStretch = Math.max(root.growingStretch, Math.abs(value));
            }
            onSettledChanged: {
                if (settled && root.started > 0)
                    root.report();
            }
        }

        Morph {
            to: Qt.rect(60, 180, 60, 60)
            radius: 30
            blend: root.step
        }

        Morph {
            id: dragged

            to: Qt.rect(380, 180, 60, 60)
            spring: Motion.interactive
            radius: 30
            blend: root.step
        }
    }

    Morph {
        id: traveller

        to: Qt.rect(40, 360, 40, 40)
        radius: 20
        color: "#e0e0e0"

        onXChanged: {
            root.peakX = Math.max(root.peakX, x);
            root.peakSpeed = Math.max(root.peakSpeed, Math.abs(velocity.x));
            root.widest = Math.max(root.widest, traveller._matrix[0]);
            if (traveller._paint[0] > 0.2 && traveller._paint[0] < 0.85)
                root.colorSteps++;
        }
        onSettledChanged: {
            if (settled && root.started > 0)
                root.report();
        }
    }

    Animatable {
        id: lead

        to: 40
        spring: Motion.quick
    }

    Morph {
        id: follower

        to: Qt.rect(lead.value, 410, 40, 20)
        spring: null
        radius: 10
        color: "#e0e0e0"

        onXChanged: {
            root.stray = Math.max(root.stray, Math.abs(x - lead.value));
            root.followerWidest = Math.max(root.followerWidest, follower._matrix[0]);
        }
        onSettledChanged: {
            if (settled && root.started > 0)
                root.report();
        }
    }

    MouseArea {
        property point grip: Qt.point(-1, -1)

        anchors.fill: parent

        onPressed: mouse => {
            const x = mouse.x - bar.x - dragged.x;
            const y = mouse.y - bar.y - dragged.y;
            grip = x >= 0 && y >= 0 && x <= dragged.width && y <= dragged.height ? Qt.point(x, y) : Qt.point(-1, -1);
        }
        onPositionChanged: mouse => {
            if (grip.x >= 0)
                dragged.to = Qt.rect(mouse.x - bar.x - grip.x, mouse.y - bar.y - grip.y, dragged.to.width, dragged.to.height);
        }
    }

    Item {
        focus: true
        Keys.onPressed: event => {
            const step = event.key - Qt.Key_0;
            if (step >= 0 && step < root.steps.length)
                root.step = step;
        }
    }

    Timer {
        running: true
        interval: 1
        onTriggered: {
            root.started = Date.now();
            traveller.to = Qt.rect(340, 360, 40, 40);
            traveller.color = "#3070e0";
            lead.to = 340;
            grower.to = Qt.rect(230, 60, 60, 60);
        }
    }
}
