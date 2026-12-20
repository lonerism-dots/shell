import QtQuick
import QtQuick.Shapes
import qs.components
import qs.components.motion
import qs.services

Item {
    id: root

    required property string name
    required property Appearance.IconStyle iconStyle
    property bool filled: false

    // Shape's geometry renderer smooths its edges only by multisampling.
    readonly property int _samples: 8
    readonly property int _revealEdge: Appearance.scaled(1)

    // A glyph lighter than Theme.surface, taken to be behind the icon, gets a
    // lower grade against glare:
    // https://developers.google.com/fonts/docs/material_symbols
    readonly property bool _onDarkSurface: root.iconStyle.color.hslLightness > Theme.surface.hslLightness

    readonly property var _axes: ({
            "wght": root.iconStyle.weight,
            "GRAD": root._onDarkSurface ? Appearance.icons.darkGrade : Appearance.icons.lightGrade,
            "opsz": root.iconStyle.size
        })
    // #Hack(shaping) Qt 6.12 shapes text at a variable font's default axes,
    // so at FILL 1 it keeps Material Symbols' outlined glyph, whose fill shows
    // seams. Goes once Qt shapes with the axes, with the Symbols service and
    // its plugin type.
    readonly property string _outlined: Symbols.outline(Appearance.icons.family, root.name, Object.assign({
        "FILL": 0
    }, root._axes), root.iconStyle.size)
    readonly property string _filledOutline: root.filled || root._fill.value > 0 ? Symbols.outline(Appearance.icons.family, root.name, Object.assign({
        "FILL": 1
    }, root._axes), root.iconStyle.size) : ""

    readonly property Animatable _fill: Animatable {
        to: root.filled ? 1 : 0
        spring: Motion.smooth
    }

    // #Hack Qt 6.12's QtRendering breaks glyphs with overlapping contours.
    // Goes once it draws them whole, for a Text.
    component Form: Shape {
        id: form

        required property string outline
        required property color color

        preferredRendererType: Shape.GeometryRenderer

        ShapePath {
            fillColor: form.color
            fillRule: ShapePath.WindingFill
            strokeWidth: -1

            PathSvg {
                path: form.outline
            }
        }
    }

    implicitWidth: root.iconStyle.size
    implicitHeight: root.iconStyle.size
    visible: Appearance.iconsPresent

    Form {
        id: outlinedForm

        anchors.fill: parent
        outline: root._outlined
        color: root.iconStyle.color
    }

    Form {
        id: filledForm

        anchors.fill: parent
        outline: root._filledOutline
        color: root.iconStyle.color
    }

    ShaderEffectSource {
        id: outlinedSource

        sourceItem: outlinedForm
        hideSource: true
        samples: root._samples
        visible: false
    }

    ShaderEffectSource {
        id: filledSource

        sourceItem: filledForm
        hideSource: true
        samples: root._samples
        visible: false
    }

    ShaderEffect {
        anchors.fill: parent

        readonly property var source: outlinedSource
        readonly property var revealed: filledSource
        readonly property vector2d size: Qt.vector2d(root.width, root.height)
        // The corners plus the edge, so a full fill draws only the filled form.
        readonly property real radius: root._fill.value * (Math.hypot(root.width, root.height) / 2 + root._revealEdge)
        readonly property real edge: root._revealEdge

        fragmentShader: Qt.resolvedUrl("../assets/shaders/reveal.frag.qsb")
    }
}
