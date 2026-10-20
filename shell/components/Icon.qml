import QtQuick
import qs.components
import qs.components.motion
import qs.services

// A Material Symbols Rounded glyph by its name, such as "wifi", in an
// Appearance.IconStyle. `filled` moves the fill along Physics.defaultEffects;
// the optical size follows the size.
Text {
    id: root

    required property string name
    required property Appearance.IconStyle style
    property bool filled: false

    // #HACK: Qt 6.12 breaks the outlines of a Material Symbols glyph from a
    // fill of about 0.997 on, with every render type, where Pango draws it
    // whole; up to 0.995 it draws it whole too. The fill stops short of 1
    // until Qt draws the full fill.
    readonly property real _fullFill: 0.99

    visible: Appearance.iconsPresent
    text: root.name
    color: root.style.color
    font.family: Appearance.icons.family
    font.pixelSize: root.style.size
    font.variableAxes: ({
        "FILL": root._fill.value,
        "wght": Appearance.icons.weight,
        "GRAD": Theme.scheme === "dark" ? Appearance.icons.darkGrade : Appearance.icons.lightGrade,
        "opsz": root.style.size
    })

    readonly property Spring _fill: Spring {
        spec: Physics.defaultEffects
        target: root.filled ? root._fullFill : 0
    }

    Component.onCompleted: root._fill.jump()
}
