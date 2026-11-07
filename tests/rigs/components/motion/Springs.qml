pragma ComponentBehavior: Bound

import QtQuick
import qs.components.motion
import Rigs

Rig {
    id: root

    readonly property list<string> springs: ["interactive", "quick", "smooth", "snappy", "bouncy"]
    property real target: 0

    function motion(name) {
        return runs.itemAt(root.springs.indexOf(name)).motion;
    }

    function play() {
        root.target = root.target === 0 ? 1 : 0;
    }

    width: 600
    height: 30 + 50 * root.springs.length
    controls: [
        Control {
            kind: Control.Button
            name: "Play"
            onActivated: root.play()
        },
        Control {
            kind: Control.Reading
            name: "Comes to rest"
            value: root.springs.map((name, index) => {
                const rest = runs.count === root.springs.length ? runs.itemAt(index).rest : -1;
                return `${name}: ${rest < 0 ? "–" : `${Math.round(rest * 1000)} ms`}`;
            }).join("\n")
        }
    ]

    Rectangle {
        anchors.fill: parent
        color: "#202020"
    }

    Repeater {
        id: runs

        model: root.springs

        delegate: Item {
            id: run

            required property string modelData
            required property int index

            readonly property Animatable motion: Animatable {
                to: root.target
                spring: Motion[run.modelData]
            }
            // Seconds of frames since the last play, and the time the motion
            // came to rest at, -1 before the first play.
            property real moving: 0
            property real rest: -1

            x: 20
            y: 20 + 50 * run.index
            width: root.width - 40
            height: 40

            Text {
                anchors.verticalCenter: parent.verticalCenter
                color: "#a0a0a0"
                text: run.modelData
            }

            Rectangle {
                x: 100 + run.motion.value * (run.width - 100 - width)
                anchors.verticalCenter: parent.verticalCenter
                width: 20
                height: 20
                radius: 10
                color: "#e0e0e0"
            }

            Connections {
                target: root

                function onTargetChanged() {
                    run.moving = 0;
                }
            }

            Connections {
                target: FrameTicker
                enabled: !run.motion.settled

                function onTicked(seconds) {
                    run.moving += seconds;
                }
            }

            Connections {
                target: run.motion

                function onSettledChanged() {
                    if (run.motion.settled)
                        run.rest = run.moving;
                }
            }
        }
    }
}
