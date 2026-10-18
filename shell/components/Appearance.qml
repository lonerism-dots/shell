pragma Singleton

import QtQuick
import qs.services

// The design language's shared values. Lengths are logical pixels.
QtObject {
    id: root

    // --- SHAPE ---

    // Corners as shares of the compositor's window corner, so square windows
    // give a square shell.
    readonly property Corners corner: Corners {}

    component Corners: QtObject {
        id: corner

        // The window corner and exponent assumed while the compositor does
        // not tell its own.
        readonly property int assumedRadius: 20
        readonly property real assumedPower: 2

        readonly property real windowRadius: Compositor.windowRadius >= 0 ? Compositor.windowRadius : corner.assumedRadius
        // 2 draws a quarter circle, more draws a squarer corner.
        readonly property real power: Compositor.windowRoundingPower >= 0 ? Compositor.windowRoundingPower : corner.assumedPower

        // An item inside the panel.
        readonly property real panelShare: 0.3
        readonly property int panel: Math.round(corner.windowRadius * corner.panelShare)
    }

    // --- SPACING ---

    readonly property Spacing spacing: Spacing {}

    component Spacing: QtObject {
        readonly property int extraSmall: 4
        readonly property int small: 8
        readonly property int medium: 12
        readonly property int large: 16
        readonly property int largeIncreased: 20
        readonly property int extraLarge: 28
        readonly property int extraLargeIncreased: 32
        readonly property int extraExtraLarge: 48
    }

    // --- TYPE ---

    // Size and line height in pixels, tracking in pixels between letters.
    readonly property Type type: Type {}

    component TypeStyle: QtObject {
        required property int size
        required property int lineHeight
        required property real tracking
        required property int weight
    }

    component Type: QtObject {
        readonly property string family: Config.values.font?.family ?? ""

        readonly property TypeStyle displayLarge: TypeStyle { size: 57; lineHeight: 64; tracking: -0.2; weight: Font.Normal }
        readonly property TypeStyle displayMedium: TypeStyle { size: 45; lineHeight: 52; tracking: 0; weight: Font.Normal }
        readonly property TypeStyle displaySmall: TypeStyle { size: 36; lineHeight: 44; tracking: 0; weight: Font.Normal }
        readonly property TypeStyle headlineLarge: TypeStyle { size: 32; lineHeight: 40; tracking: 0; weight: Font.Normal }
        readonly property TypeStyle headlineMedium: TypeStyle { size: 28; lineHeight: 36; tracking: 0; weight: Font.Normal }
        readonly property TypeStyle headlineSmall: TypeStyle { size: 24; lineHeight: 32; tracking: 0; weight: Font.Normal }
        readonly property TypeStyle titleLarge: TypeStyle { size: 22; lineHeight: 28; tracking: 0; weight: Font.Normal }
        readonly property TypeStyle titleMedium: TypeStyle { size: 16; lineHeight: 24; tracking: 0.2; weight: Font.Medium }
        readonly property TypeStyle titleSmall: TypeStyle { size: 14; lineHeight: 20; tracking: 0.1; weight: Font.Medium }
        readonly property TypeStyle bodyLarge: TypeStyle { size: 16; lineHeight: 24; tracking: 0.5; weight: Font.Normal }
        readonly property TypeStyle bodyMedium: TypeStyle { size: 14; lineHeight: 20; tracking: 0.2; weight: Font.Normal }
        readonly property TypeStyle bodySmall: TypeStyle { size: 12; lineHeight: 16; tracking: 0.4; weight: Font.Normal }
        readonly property TypeStyle labelLarge: TypeStyle { size: 14; lineHeight: 20; tracking: 0.1; weight: Font.Medium }
        readonly property TypeStyle labelMedium: TypeStyle { size: 12; lineHeight: 16; tracking: 0.5; weight: Font.Medium }
        readonly property TypeStyle labelSmall: TypeStyle { size: 11; lineHeight: 16; tracking: 0.5; weight: Font.Medium }
    }

    // --- STATE LAYERS ---

    // The opacity of the content color laid over a surface in each state.
    readonly property State state: State {}

    component State: QtObject {
        readonly property real hover: 0.08
        readonly property real focus: 0.1
        readonly property real pressed: 0.1
        readonly property real dragged: 0.16
    }

    // --- ICONS ---

    readonly property Icons icons: Icons {}

    component Icons: QtObject {
        readonly property string family: "Material Symbols Rounded"
        readonly property int weight: 400
        readonly property int darkGrade: -25
        readonly property int lightGrade: 0
    }

    // --- FONTS ---

    readonly property bool iconsPresent: Qt.fontFamilies().includes(root.icons.family)

    property var _logged: ({})

    function _report(family, consequence) {
        if (!family || Qt.fontFamilies().includes(family) || root._logged[family])
            return;
        root._logged[family] = true;
        console.warn(`appearance: the font ${family} is missing; ${consequence}`);
    }

    readonly property string _textFamily: root.type.family
    on_TextFamilyChanged: root._report(root._textFamily, "text falls back to another")

    Component.onCompleted: {
        root._report(root.type.family, "text falls back to another");
        root._report(root.icons.family, "icons are not drawn");
    }
}
