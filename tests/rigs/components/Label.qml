pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import Rigs

Rig {
    id: root

    readonly property list<string> texts: ["The quick brown fox", "<b>Markup</b> stays text"]
    property string text: root.texts[0]
    readonly property list<int> sizes: [Appearance.type.size.small, Appearance.type.size.regular, Appearance.type.size.large]
    readonly property list<int> weights: [Appearance.type.weight.light, Appearance.type.weight.regular, Appearance.type.weight.heavy]

    readonly property int _margin: 40

    readonly property alias background: background

    // By the index of its size and of its weight.
    function label(size, weight) {
        return labels.itemAt(size * root.weights.length + weight);
    }

    // The labels grow with the scale, and the scene with them.
    width: grid.width + 2 * root._margin
    height: grid.height + 2 * root._margin
    controls: [
        Control {
            kind: Control.Choice
            name: "Text"
            choices: root.texts
            value: root.texts.indexOf(root.text)
            onActivated: index => root.text = root.texts[index]
        }
    ]

    Rectangle {
        id: background

        anchors.fill: parent
        color: "#202020"
    }

    Grid {
        id: grid

        anchors.centerIn: parent
        columns: root.weights.length
        columnSpacing: 24
        rowSpacing: 16

        Repeater {
            id: labels

            model: root.sizes.length * root.weights.length

            delegate: Label {
                required property int index

                text: root.text
                textStyle: Appearance.TextStyle {
                    size: root.sizes[Math.floor(index / root.weights.length)]
                    weight: root.weights[index % root.weights.length]
                    color: "#e0e0e0"
                }
            }
        }
    }
}
