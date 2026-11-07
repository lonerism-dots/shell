pragma ComponentBehavior: Bound

import QtQuick
import qs.components.motion
import qs.components

Item {
    id: root

    readonly property var steps: ["None", "Subtle", "Regular", "Strong"]
    property int step: Motion.Regular
    property bool dark: false

    readonly property alias stripes: stripes
    readonly property alias blur: blur
    readonly property alias circle: circle

    width: 400
    height: 300

    Rectangle {
        anchors.fill: parent
        color: "#202020"
    }

    Text {
        x: 20
        y: 12
        color: "#e0e0e0"
        text: `blur ${blur.shown ? "shown" : "hidden"}, ${root.steps[root.step]}, fill ${root.dark ? "dark" : "light"} (space, 0–3, c); drag the circle`
    }

    Item {
        id: stripes

        x: 20
        y: 40
        width: 360
        height: 240

        Repeater {
            model: 12

            delegate: Rectangle {
                required property int index

                x: index * 30
                width: 15
                height: stripes.height
                color: Qt.rgba(0.9, 0.9, 0.9, 0.6)
            }
        }
    }

    Blur {
        id: blur

        source: stripes
        mask: circle
        strength: root.step
    }

    Morph {
        id: circle

        to: Qt.rect(150, 110, 100, 100)
        spring: Motion.interactive
        radius: 50
        opacity: 0.3
        color: root.dark ? "#101010" : "#e0e0e0"
    }

    MouseArea {
        property point grip: Qt.point(-1, -1)

        anchors.fill: parent

        onPressed: mouse => {
            const x = mouse.x - circle.x;
            const y = mouse.y - circle.y;
            grip = x >= 0 && y >= 0 && x <= circle.width && y <= circle.height ? Qt.point(x, y) : Qt.point(-1, -1);
        }
        onPositionChanged: mouse => {
            if (grip.x >= 0)
                circle.to = Qt.rect(mouse.x - grip.x, mouse.y - grip.y, circle.to.width, circle.to.height);
        }
    }

    Item {
        focus: true
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Space) {
                blur.shown = !blur.shown;
                return;
            }
            if (event.key === Qt.Key_C) {
                root.dark = !root.dark;
                return;
            }
            const step = event.key - Qt.Key_0;
            if (step >= 0 && step < root.steps.length)
                root.step = step;
        }
    }
}
