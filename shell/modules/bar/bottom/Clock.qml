pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.services

// The time and the date from Time, a line each, centered across the panel.
Column {
    id: root

    readonly property Appearance.TextStyle style: Appearance.TextStyle {
        size: Appearance.type.size.large
        weight: Appearance.type.weight.regular
        color: Theme.content.primary
    }

    Repeater {
        model: Time.lines

        delegate: Label {
            required property string modelData

            x: Math.round((root.width - width) / 2)
            style: root.style
            text: modelData
        }
    }
}
