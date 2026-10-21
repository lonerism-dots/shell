pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.modules.bar
import qs.services

// The time and the date from Time, a line each, centered on one another. Its
// size comes from its text style, not from the width it is given.
BarItem {
    id: root

    readonly property Appearance.TextStyle style: Appearance.TextStyle {
        size: Appearance.type.size.large
        weight: Appearance.type.weight.regular
        color: Theme.content.primary
    }

    implicitWidth: lines.implicitWidth
    implicitHeight: lines.implicitHeight

    Column {
        id: lines

        Repeater {
            model: Time.lines

            delegate: Label {
                required property string modelData

                x: Math.round((lines.width - width) / 2)
                style: root.style
                text: modelData
            }
        }
    }
}
