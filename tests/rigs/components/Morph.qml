pragma ComponentBehavior: Bound

import QtQuick
import qs.components.motion
import qs.components

Item {
    id: root

    readonly property var steps: ["None", "Subtle", "Regular", "Strong"]
    property int step: Motion.Regular
    property bool played: false

    readonly property alias background: background
    readonly property alias bar: bar
    readonly property alias grower: grower
    readonly property alias traveller: traveller
    readonly property alias lead: lead
    readonly property alias follower: follower

    function play() {
        root.played = !root.played;
    }

    width: 600
    height: 450

    Rectangle {
        id: background

        anchors.fill: parent
        color: "#202020"
    }

    Text {
        x: 40
        y: 12
        color: "#e0e0e0"
        text: `blend ${root.steps[root.step]} (0–3); space: play; drag the right circle`
    }

    Morph {
        id: bar

        to: Qt.rect(40, 40, 520, 60)
        radius: 30
        blend: root.step
        color: "#e0e0e0"

        Morph {
            id: grower

            to: Qt.rect(230, 60, 60, root.played ? 60 : 0)
            transformOrigin: Item.Top
            spring: Motion.snappy
            radius: 30
            blend: root.step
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

        to: Qt.rect(root.played ? 340 : 40, 360, 40, 40)
        radius: 20
        color: root.played ? "#3070e0" : "#e0e0e0"
    }

    Animatable {
        id: lead

        to: root.played ? 340 : 40
        spring: Motion.quick
    }

    Morph {
        id: follower

        to: Qt.rect(lead.value, 410, 40, 20)
        spring: null
        radius: 10
        color: "#e0e0e0"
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
            if (event.key === Qt.Key_Space) {
                root.play();
                return;
            }
            const step = event.key - Qt.Key_0;
            if (step >= 0 && step < root.steps.length)
                root.step = step;
        }
    }
}
