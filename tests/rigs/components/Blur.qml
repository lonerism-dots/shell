pragma ComponentBehavior: Bound

import QtQuick
import qs.components.motion
import qs.components
import Rigs

Rig {
    id: root

    readonly property var steps: ["None", "Subtle", "Regular", "Strong"]
    property int step: Motion.Regular
    property bool dark: false

    readonly property alias blur: blur
    readonly property alias circle: circle

    width: 400
    height: 300
    controls: [
        Control {
            kind: Control.Switch
            name: "Shown"
            value: blur.shown
            onActivated: value => blur.shown = value
        },
        Control {
            kind: Control.Choice
            name: "Strength"
            choices: root.steps
            value: root.step
            onActivated: value => root.step = value
        },
        Control {
            kind: Control.Switch
            name: "Dark fill"
            value: root.dark
            onActivated: value => root.dark = value
        },
        Control {
            kind: Control.Reading
            name: "Progress"
            value: blur.progress.toFixed(2)
        }
    ]

    // The whole scene, so the circle has something to blur wherever it goes.
    Item {
        id: backdrop

        anchors.fill: parent

        Rectangle {
            anchors.fill: parent
            color: "#202020"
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
    }

    Blur {
        id: blur

        source: backdrop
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
}
