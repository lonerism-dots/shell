import QtQuick
import qs.components

Text {
    id: root

    required property Appearance.TextStyle style

    color: root.style.color
    textFormat: Text.PlainText
    font.family: Appearance.type.family
    font.pixelSize: root.style.size
    font.weight: root.style.weight
    // Empty, so a style name in the application font, such as qt6ct sets,
    // does not override the weight.
    font.styleName: ""
    // The optical size follows the size, so small text is drawn sturdier.
    font.variableAxes: ({ "wght": root.style.weight, "opsz": root.style.size })
}
