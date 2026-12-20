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
    readonly property real scale: Config.value("appearance.scale", {
        min: root.minScale,
        max: root.maxScale
    }) ?? 1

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
        readonly property real _windowPower: Compositor.windowRoundingPower >= 0 ? Compositor.windowRoundingPower : corner.assumedPower
        // Hyprland's WindowPresentation::rounding() scales the radius by power.
        readonly property real effectiveWindowRadius: corner.windowRadius * corner._windowPower / 2
        // 2 draws a quarter circle, more draws a squarer corner.
        readonly property real power: Math.max(1, Math.min(10, corner._windowPower))

        readonly property var _element: Config.value("appearance.elementCorners", {
            choices: ["auto", "round"],
            min: 0
        })
        readonly property bool automatic: typeof corner._element !== "number" && corner._element !== "round"
        // Box draws at most half its side, so this rounds fully.
        readonly property int _roundRadius: 1 << 30
        readonly property int element: typeof corner._element === "number" ? Math.round(corner._element) : corner._element === "round" ? corner._roundRadius : Math.round(corner.effectiveWindowRadius)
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
        // Qt matches an empty family as a name, not as its default, so an
        // empty one takes the application's font.
        readonly property string family: Config.value("appearance.font") || Application.font.family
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

    function _reportMissing(family, kind) {
        if (family && !Qt.fontFamilies().includes(family))
            Reporter.report("other", kind, {
                family
            });
    }

    readonly property string _textFamily: root.type.family
    on_TextFamilyChanged: root._reportMissing(root._textFamily, "missingTextFont")

    Component.onCompleted: {
        root._reportMissing(root.type.family, "missingTextFont");
        root._reportMissing(root.icons.family, "missingIconFont");
    }
}
