pragma ComponentBehavior: Bound

import QtQuick
import qs.components.motion

Item {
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
    height: 60 + 50 * root.springs.length

    Rectangle {
        anchors.fill: parent
        color: "#202020"
    }

    Text {
        x: 20
        y: 12
        color: "#e0e0e0"
        text: "space: send the dots to the other side"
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

            x: 20
            y: 50 + 50 * run.index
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
        }
    }

    Item {
        focus: true
        Keys.onSpacePressed: root.play()
    }
}
