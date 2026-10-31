pragma Singleton

import QtQuick
import qs.components
import qs.services

// Lengths are logical pixels, times `scale`.
QtObject {
    id: root

    // --- SCALE ---

    readonly property real minScale: 0.5
    readonly property real maxScale: 2
    readonly property real scale: Config.values.shell?.scale ?? 1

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
        // Box draws at most half its side, so this rounds fully.
        readonly property int _roundRadius: 1 << 30
        readonly property int element: typeof corner._element === "number" ? Math.round(corner._element) : corner._element === "round" ? corner._roundRadius : Math.round(corner.windowRadius * corner.elementShare)
    }

    // --- SPACING ---

    readonly property Spacing spacing: Spacing {}

    component Spacing: QtObject {
        readonly property int small: Appearance.scaled(4)
        readonly property int regular: Appearance.scaled(8)
        readonly property int large: Appearance.scaled(12)
        readonly property int larger: Appearance.scaled(16)
    }

    // --- TYPE ---

    // Sizes in pixels, weights on the 100 to 900 scale.
    readonly property Type type: Type {}

    component Type: QtObject {
        readonly property string family: Config.values.font?.family ?? ""
        readonly property TypeSizes size: TypeSizes {}
        readonly property TypeWeights weight: TypeWeights {}
    }

    component TypeSizes: QtObject {
        readonly property int small: Appearance.scaled(12)
        readonly property int regular: Appearance.scaled(14)
        readonly property int large: Appearance.scaled(16)
    }

    component TypeWeights: QtObject {
        readonly property int light: 200
        readonly property int regular: 400
        readonly property int heavy: 600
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

    Component.onCompleted: {
        Config.addCheck(values => root._isScale(values.shell?.scale) ? [] : [`[shell] scale ${values.shell?.scale} is not from ${root.minScale} to ${root.maxScale}`]);
        root._report(root.type.family, "text falls back to another");
        root._report(root.icons.family, "icons are not drawn");
    }
}
