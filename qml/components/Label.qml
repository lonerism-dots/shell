import QtQuick
import qs.components

Text {
    id: root

    required property Appearance.TextStyle textStyle

    color: root.textStyle.color
    textFormat: Text.PlainText
    font.family: Appearance.type.family
    font.pixelSize: root.textStyle.size
    font.weight: root.textStyle.weight
    // Empty, so a style name in the application font, such as qt6ct sets,
    // does not override the weight.
    font.styleName: ""
    font.variableAxes: ({
            "wght": root.textStyle.weight,
            "opsz": root.textStyle.size
        })
}
