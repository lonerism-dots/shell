pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.modules.bar
import qs.services

// Sized by its text style, not by `available`.
BarItem {
    id: root

    readonly property Appearance.TextStyle textStyle: Appearance.TextStyle {
        size: Appearance.type.size.large
        weight: Appearance.type.weight.regular
        color: Theme.content.primary
    }

    readonly property bool _vertical: root.orientation === Qt.Vertical

    implicitWidth: root._vertical ? lines.implicitWidth : line.implicitWidth
    implicitHeight: root._vertical ? lines.implicitHeight : line.implicitHeight

    Label {
        id: line

        visible: !root._vertical
        textStyle: root.textStyle
        text: Time.line
    }

    Column {
        id: lines

        visible: root._vertical

        Repeater {
            model: Time.lines

            delegate: Label {
                required property string modelData

                x: Math.round((lines.width - width) / 2)
                textStyle: root.textStyle
                text: modelData
            }
        }
    }
}
