import QtQuick
import qs.components
import Rigs

Rig {
    id: root

    readonly property list<int> sizes: [16, 24, 48, 96]
    property int size: 96
    property bool filled: false

    readonly property alias background: background
    readonly property alias icon: icon

    width: 160
    height: 160
    controls: [
        Control {
            kind: Control.Switch
            name: "Filled"
            value: root.filled
            onActivated: value => root.filled = value
        },
        Control {
            kind: Control.Choice
            name: "Size"
            choices: root.sizes.map(String)
            value: root.sizes.indexOf(root.size)
            onActivated: index => root.size = root.sizes[index]
        }
    ]

    Rectangle {
        id: background

        anchors.fill: parent
        color: "#202020"
    }

    Icon {
        id: icon

        anchors.centerIn: parent
        name: "home"
        filled: root.filled
        iconStyle: Appearance.IconStyle {
            size: root.size
            weight: Appearance.type.weight.regular
            color: "#e0e0e0"
        }
    }
}
