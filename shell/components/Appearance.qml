pragma Singleton

import QtQuick
import qs.services

// Lengths are logical pixels, times `scale`.
QtObject {
    id: root

    // --- SCALE ---

    readonly property real minScale: 0.5
    readonly property real maxScale: 2
    readonly property var _scale: Config.values.shell?.scale
    readonly property bool _scaleValid: root._isScale(root._scale)
    readonly property real scale: root._scaleValid ? root._scale : 1

    function _isScale(value) {
        return typeof value === "number" && value >= root.minScale && value <= root.maxScale;
    }

    function scaled(length) {
        return Math.round(length * root.scale);
    }

    // --- SHAPE ---

    readonly property Corners corner: Corners {}

    component Corners: QtObject {
        id: corner

        readonly property int assumedRadius: 20
        readonly property real assumedPower: 2

        readonly property real windowRadius: Compositor.windowRadius >= 0 ? Compositor.windowRadius : corner.assumedRadius
        // 2 draws a quarter circle, more draws a squarer corner.
        readonly property real power: Compositor.windowRoundingPower >= 0 ? Compositor.windowRoundingPower : corner.assumedPower

        readonly property real elementShare: 0.3
        readonly property var _element: Config.values.corners?.elements
        // Box draws at most half its side, so "round" rounds fully.
        readonly property int element: typeof corner._element === "number" ? Math.round(corner._element) : corner._element === "round" ? 1 << 30 : Math.round(corner.windowRadius * corner.elementShare)
    }

    // --- SPACING ---

    readonly property Spacing spacing: Spacing {
        scale: root.scale
    }

    component Spacing: QtObject {
        id: spacing

        required property real scale

        readonly property int inside: Math.round(4 * spacing.scale)
        readonly property int between: Math.round(8 * spacing.scale)
    }

    // --- TYPE ---

    // Sizes in pixels, weights on the 100 to 900 scale.
    readonly property Type type: Type {
        scale: root.scale
    }

    component Type: QtObject {
        id: type

        required property real scale

        readonly property string family: Config.values.font?.family ?? ""
        readonly property TypeSizes size: TypeSizes {
            scale: type.scale
        }
        readonly property TypeWeights weight: TypeWeights {}
    }

    component TypeSizes: QtObject {
        id: sizes

        required property real scale

        readonly property int regular: Math.round(14 * sizes.scale)
        readonly property int large: Math.round(16 * sizes.scale)
    }

    component TypeWeights: QtObject {
        readonly property int regular: 400
    }

    // `color` is a role of Theme.content.
    component TextStyle: QtObject {
        required property int size
        required property int weight
        required property color color
    }

    // --- ICONS ---

    readonly property Icons icons: Icons {}

    component Icons: QtObject {
        readonly property string family: "Material Symbols Rounded"
        readonly property int darkGrade: -25
        readonly property int lightGrade: 0
    }

    // `weight` is one of Appearance.type.weight, so its lines match the text
    // beside it; `color` is a role of Theme.content.
    component IconStyle: QtObject {
        required property int size
        required property int weight
        required property color color
    }

    // --- FONTS ---

    readonly property bool iconsPresent: Qt.fontFamilies().includes(root.icons.family)

    property var _logged: ({})

    function _report(family, consequence) {
        if (!family || Qt.fontFamilies().includes(family) || root._logged[family])
            return;
        root._logged[family] = true;
        // #TODO (logs): report as a notification, once there are any.
        console.warn(`appearance: the font ${family} is missing; ${consequence}`);
    }

    readonly property string _textFamily: root.type.family
    on_TextFamilyChanged: root._report(root._textFamily, "text falls back to another")

    on_ScaleChanged: root._reportScale()

    function _reportScale() {
        if (root._scale === undefined || root._isScale(root._scale) || root._logged["scale " + root._scale])
            return;
        root._logged["scale " + root._scale] = true;
        // #TODO (logs): report as a notification, once there are any.
        console.warn(`appearance: [shell] scale ${root._scale} is not from ${root.minScale} to ${root.maxScale}; 1 holds`);
    }

    Component.onCompleted: {
        root._reportScale();
        root._report(root.type.family, "text falls back to another");
        root._report(root.icons.family, "icons are not drawn");
    }
}
