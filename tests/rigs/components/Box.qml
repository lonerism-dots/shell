import QtQuick
import qs.components
import Rigs

Rig {
    id: root

    readonly property list<real> radii: [0, 12, 24, 48, 96]
    readonly property list<real> powers: [2, 3, 4, 6]
    readonly property list<string> shapes: ["square", "wide"]
    property real radius: 24
    property real power: 2
    property bool wide: false

    readonly property alias background: background
    readonly property alias box: box

    width: 400
    height: 300
    controls: [
        Control {
            kind: Control.Choice
            name: "Radius"
            choices: root.radii.map(String)
            value: root.radii.indexOf(root.radius)
            onActivated: index => root.radius = root.radii[index]
        },
        Control {
            kind: Control.Choice
            name: "Power"
            choices: root.powers.map(String)
            value: root.powers.indexOf(root.power)
            onActivated: index => root.power = root.powers[index]
        },
        Control {
            kind: Control.Choice
            name: "Shape"
            choices: root.shapes
            value: root.wide ? 1 : 0
            onActivated: index => root.wide = index === 1
        }
    ]

    Rectangle {
        id: background

        anchors.fill: parent
        color: "#202020"
    }

    Box {
        id: box

        anchors.centerIn: parent
        width: root.wide ? 300 : 200
        height: root.wide ? 100 : 200
        radius: root.radius
        power: root.power
        color: "#e0e0e0"
    }
}
