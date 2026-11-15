import QtQuick
import QtQuick.Effects
import qs.components
import qs.components.motion

// While shown, draws `source` in its place, blurred where `mask` covers it as
// far as the blur has come in. Sits over `source`, under `mask`. The mask is
// read by the alpha its content draws; the mask's own opacity does not count.
Item {
    id: root

    property Item source: null
    property Item mask: null
    property bool shown: false
    property var spring: Motion.smooth
    property int strength: Motion.Regular

    // MultiEffect's blurMax by Motion.Strength, in logical pixels. Above 64,
    // the top of Qt's meaningful range, its blur widens up to 128 and draws
    // nothing from 150, as measured; 56 at scale 2 makes 112.
    readonly property list<int> _radii: [0, 18, 32, 56]

    // 0 hidden, 1 shown.
    readonly property real progress: Math.max(0, Math.min(1, fade.value))

    readonly property bool _active: root.source !== null && root.mask !== null && (root.shown || fade.value !== 0)
    // Room around the mask for a shape drawn past its item, such as a
    // stretched Morph.
    readonly property real _maskRoom: root.mask ? Math.max(root.mask.width, root.mask.height) / 2 : 0
    readonly property point _sourceAt: root.source && root.parent ? root._map(root.source, 0, 0, root.source.x, root.source.y) : Qt.point(0, 0)
    readonly property point _maskAt: root.mask ? root._map(root.mask, -root._maskRoom, -root._maskRoom, root.mask.x, root.mask.y) : Qt.point(0, 0)

    // `x` and `y` only make the mapping follow the item when it moves.
    function _map(item, left, top, x, y) {
        return root.parent.mapFromItem(item, left, top);
    }

    x: root._sourceAt.x
    y: root._sourceAt.y
    width: root.source?.width ?? 0
    height: root.source?.height ?? 0
    visible: root._active

    Animatable {
        id: fade

        to: root.shown ? 1 : 0
        spring: root.spring
    }

    ShaderEffectSource {
        id: sharp

        sourceItem: root.source
        hideSource: root._active
        live: root._active
        visible: false
    }

    MultiEffect {
        id: blurred

        width: root.width
        height: root.height
        source: sharp
        blurEnabled: true
        blur: root.strength === Motion.None ? 0 : 1
        blurMax: Appearance.scaled(root._radii[root.strength])
        // #REVIEW Check the blur is drawn only inside `source`, so where `mask`
        // reaches past it the blur ends at the source's edge. Once a use has
        // a mask larger than its source, decide whether Blur grows past its
        // source, as autoPaddingEnabled grows this effect to fit a blur of
        // blurMax.
        autoPaddingEnabled: false
        visible: false
    }

    ShaderEffectSource {
        id: soft

        sourceItem: blurred
        live: root._active
        visible: false
    }

    ShaderEffectSource {
        id: shape

        sourceItem: root.mask
        sourceRect: root.mask ? Qt.rect(-root._maskRoom, -root._maskRoom, root.mask.width + 2 * root._maskRoom, root.mask.height + 2 * root._maskRoom) : Qt.rect(0, 0, 0, 0)
        live: root._active
        visible: false
    }

    ShaderEffect {
        anchors.fill: parent

        readonly property var sharpSource: sharp
        readonly property var softSource: soft
        readonly property var maskSource: shape
        readonly property vector2d size: Qt.vector2d(root.width, root.height)
        // The mask's texture in this item's pixels.
        readonly property vector4d maskRect: Qt.vector4d(root._maskAt.x - root.x, root._maskAt.y - root.y, shape.sourceRect.width, shape.sourceRect.height)
        readonly property real progress: root.progress

        fragmentShader: Qt.resolvedUrl("../assets/shaders/blur.frag.qsb")
    }
}
