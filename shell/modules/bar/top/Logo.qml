import QtQuick
import QtQuick.Effects
import qs.modules.bar
import qs.services

// The system's logo, in the color of text, as wide as it is given; nothing
// without one.
// #TODO (commandpalette): open the command palette on a click.
BarItem {
    id: root

    readonly property int size: root.available

    implicitWidth: Os.logo ? root.size : 0
    implicitHeight: Os.logo ? root.size : 0

    Image {
        id: shape

        anchors.fill: parent
        source: Os.logo
        sourceSize: Qt.size(root.size, root.size)
        visible: false
    }

    Rectangle {
        id: fill

        anchors.fill: parent
        color: Theme.content.primary
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: fill
        maskEnabled: true
        maskSource: shape
        // The mask follows the logo's alpha from 0 to 1, keeping its antialiased
        // edge.
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }
}
