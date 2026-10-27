import QtQuick
import qs.components
import qs.modules.core.surface
import qs.modules.bar.top
import qs.modules.bar.center
import qs.modules.bar.bottom

Panel {
    id: root

    required property Surface surface
    required property string screenName

    readonly property int available: root.width - 2 * Appearance.spacing.between
    // The size an item's part grows from and shrinks to, around its center.
    readonly property real absentShare: 0.4

    insets: Qt.vector4d(0, 0, 0, BarTokens.thickness)
    implicitWidth: BarTokens.thickness

    Top {
        x: Appearance.spacing.between
        y: root.surface.insets.x + Appearance.spacing.between
        available: root.available
        screenName: root.screenName
        bar: root
    }

    Center {
        id: centerZone

        x: Appearance.spacing.between
        // Settled on a whole pixel, and off it by half of what the length still
        // has to change.
        y: Math.round((root.height - centerZone.implicitHeight) / 2) + (centerZone.implicitHeight - centerZone.length) / 2
        available: root.available
        screenName: root.screenName
        bar: root
    }

    Bottom {
        id: bottomZone

        x: Appearance.spacing.between
        y: root.height - root.surface.insets.z - Appearance.spacing.between - bottomZone.length
        available: root.available
        screenName: root.screenName
        bar: root
    }
}
