import QtQuick
import qs.components.motion
import Rigs

Rig {
    id: root

    readonly property list<string> springs: ["none", "interactive", "quick", "smooth", "snappy", "bouncy"]
    property string spring: "smooth"
    property real target: 0
    // While true, the dot turns back once it is halfway.
    property bool _reversing: false

    readonly property alias motion: motion

    function play() {
        root.target = root.target === 0 ? 1 : 0;
    }

    function reverseMidway() {
        root._reversing = true;
        root.play();
    }

    width: 600
    height: 120
    controls: [
        Control {
            kind: Control.Button
            name: "To the other side"
            onActivated: root.play()
        },
        Control {
            kind: Control.Button
            name: "Reverse midway"
            onActivated: root.reverseMidway()
        },
        Control {
            kind: Control.Button
            name: "Snap"
            onActivated: motion.snap()
        },
        Control {
            kind: Control.Button
            name: "Launch from the middle"
            onActivated: motion.launch(0.5, root.target === 0 ? 4 : -4)
        },
        Control {
            kind: Control.Choice
            name: "Spring"
            choices: root.springs
            value: root.springs.indexOf(root.spring)
            onActivated: index => root.spring = root.springs[index]
        },
        Control {
            kind: Control.Reading
            name: "Value"
            value: motion.value.toFixed(3)
        },
        Control {
            kind: Control.Reading
            name: "Velocity"
            value: motion.velocity.toFixed(3)
        }
    ]

    Animatable {
        id: motion

        to: root.target
        spring: root.spring === "none" ? null : Motion[root.spring]

        onValueChanged: {
            if (root._reversing && (motion.to === 1 ? motion.value >= 0.5 : motion.value <= 0.5)) {
                root._reversing = false;
                root.play();
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#202020"
    }

    Rectangle {
        x: 40
        y: (root.height - height) / 2
        width: root.width - 80
        height: 2
        color: "#606060"
    }

    Rectangle {
        x: 40 + motion.value * (root.width - 80) - width / 2
        y: (root.height - height) / 2
        width: 24
        height: 24
        radius: 12
        color: "#e0e0e0"
    }
}
