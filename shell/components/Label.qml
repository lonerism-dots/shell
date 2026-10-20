import QtQuick
import qs.components
import qs.services

// Text in one of Appearance's type styles, its glyphs snapped to the pixel
// grid only vertically, so their widths keep their drawn shape.
Text {
    id: root

    property QtObject style: Appearance.type.labelMedium

    color: Theme.content.primary
    textFormat: Text.PlainText
    font.family: root.style.family
    font.pixelSize: root.style.size
    font.weight: root.style.weight
    // Empty, so a style name in the application font, such as qt6ct sets,
    // does not override the weight.
    font.styleName: ""
    font.letterSpacing: root.style.tracking
    font.hintingPreference: Font.PreferVerticalHinting
}
