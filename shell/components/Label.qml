import QtQuick
import qs.components
import qs.services

// Text in one of Appearance's type styles, its glyphs snapped to the pixel
// grid only vertically, so their widths keep their drawn shape.
Text {
    id: root

    property QtObject style: Appearance.type.labelMedium

    color: Theme.on.surface
    textFormat: Text.PlainText
    font.family: root.style.family
    font.pixelSize: root.style.size
    font.weight: root.style.weight
    font.letterSpacing: root.style.tracking
    font.hintingPreference: Font.PreferVerticalHinting
}
