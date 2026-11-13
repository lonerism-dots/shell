pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import Rigs

Rig {
    id: root

    readonly property var spacings: ({
            small: Appearance.spacing.small,
            regular: Appearance.spacing.regular,
            large: Appearance.spacing.large,
            larger: Appearance.spacing.larger
        })
    readonly property int _margin: 40

    // The content grows with the scale, and the scene with it.
    width: tokens.width + 2 * root._margin
    height: tokens.height + 2 * root._margin
    controls: [
        Control {
            kind: Control.Reading
            name: "Scale"
            value: Appearance.scale
        },
        Control {
            kind: Control.Reading
            name: "Spacing"
            value: Object.entries(root.spacings).map(([name, length]) => `${name}: ${length}`).join("\n")
        },
        Control {
            kind: Control.Reading
            name: "Type"
            value: `small: ${Appearance.type.size.small}\nregular: ${Appearance.type.size.regular}\nlarge: ${Appearance.type.size.large}`
        },
        Control {
            kind: Control.Reading
            name: "Corners"
            value: `element: ${Appearance.corner.element}\npower: ${Appearance.corner.power}`
        }
    ]

    Rectangle {
        anchors.fill: parent
        color: "#202020"
    }

    Column {
        id: tokens

        anchors.centerIn: parent
        spacing: Appearance.spacing.larger

        Repeater {
            model: Object.keys(root.spacings)

            delegate: Row {
                id: pair

                required property string modelData

                spacing: root.spacings[pair.modelData]

                Repeater {
                    model: 2

                    delegate: Box {
                        width: 24
                        height: 24
                        radius: 4
                        color: "#e0e0e0"
                    }
                }
            }
        }

        Box {
            width: 160
            height: 60
            color: "#e0e0e0"
        }

        Row {
            spacing: Appearance.spacing.large

            Repeater {
                model: [Appearance.type.size.small, Appearance.type.size.regular, Appearance.type.size.large]

                delegate: Label {
                    required property int modelData

                    text: "Aa"
                    textStyle: Appearance.TextStyle {
                        size: modelData
                        weight: Appearance.type.weight.regular
                        color: "#e0e0e0"
                    }
                }
            }
        }
    }
}
