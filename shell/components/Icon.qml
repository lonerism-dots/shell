import QtQuick
import qs.components
import qs.components.motion
import qs.services

Text {
    id: root

    required property string name
    required property Appearance.IconStyle style
    property bool filled: false

    // #HACK: Qt 6.12 breaks a Material Symbols glyph's outlines from a fill of
    // about 0.997 on; goes once Qt draws the full fill.
    readonly property real _fullFill: 0.99

    visible: Appearance.iconsPresent
    text: root.name
    color: root.style.color
    font.family: Appearance.icons.family
    font.pixelSize: root.style.size
    font.variableAxes: ({
        "FILL": root._fill.value,
        "wght": root.style.weight,
        "GRAD": Theme.scheme === "dark" ? Appearance.icons.darkGrade : Appearance.icons.lightGrade,
        "opsz": root.style.size
    })

    readonly property Spring _fill: Spring {
        spec: Physics.defaultEffects
        target: root.filled ? root._fullFill : 0
    }

    Component.onCompleted: root._fill.jump()
}
