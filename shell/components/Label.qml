import QtQuick
import qs.components
import qs.services

// Text in one of Appearance's type styles, its glyphs kept to their drawn
// shape instead of snapped to the pixel grid.
Text {
    id: root

    property QtObject style: Appearance.type.labelMedium

    color: Theme.on.surface
    textFormat: Text.PlainText
    font.family: root.style.family
    font.pixelSize: root.style.size
    font.weight: root.style.weight
    font.letterSpacing: root.style.tracking
    font.hintingPreference: Font.PreferNoHinting
}
