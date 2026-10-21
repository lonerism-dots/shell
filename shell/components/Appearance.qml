pragma Singleton

import QtQuick
import qs.services

// The design language's shared values. Lengths are logical pixels.
QtObject {
    id: root

    // --- SHAPE ---

    // The corners of the shell's elements: by `[corners] elements`, a share of
    // the compositor's window corner, so square windows give a square shell.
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

        // An element's radius for `[corners] elements = "auto"`.
        readonly property real elementShare: 0.3
        readonly property var _element: Config.values.corners?.elements
        // "round" rounds an element fully: Box draws at most half its side.
        readonly property int element: typeof corner._element === "number" ? Math.round(corner._element) : corner._element === "round" ? 1 << 30 : Math.round(corner.windowRadius * corner.elementShare)
    }

    // --- SPACING ---

    readonly property Spacing spacing: Spacing {}

    component Spacing: QtObject {
        // Inside an element, such as between its icon and its text.
        readonly property int inside: 4
        // Between neighbouring elements of a group.
        readonly property int between: 8
        // Between groups.
        readonly property int group: 16
        // Between a popup's edge and its content.
        readonly property int edge: 12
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
        readonly property int small: 12
        readonly property int regular: 14
        readonly property int large: 16
    }

    component TypeWeights: QtObject {
        readonly property int light: 300
        readonly property int regular: 400
        readonly property int heavy: 600
    }

    // One step of each scale; `color` is a role of Theme.content.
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
        readonly property IconSizes size: IconSizes {}
    }

    // In pixels. The first three are the text sizes of the same names, so an
    // icon in a line of text stands as tall as the text.
    component IconSizes: QtObject {
        readonly property int small: root.type.size.small
        readonly property int regular: root.type.size.regular
        readonly property int large: root.type.size.large
        readonly property int larger: 20
        readonly property int largest: 24
    }

    // One size of Appearance.icons.size, one weight of Appearance.type.weight,
    // so an icon's lines match the text beside it; `color` is a role of
    // Theme.content.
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
        root._report(root.type.family, "text falls back to another");
        root._report(root.icons.family, "icons are not drawn");
    }
}
