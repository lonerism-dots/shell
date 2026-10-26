import QtQuick
import qs.components
import qs.modules.bar.top
import qs.modules.bar.center
import qs.modules.bar.bottom

Item {
    id: root

    required property int frame
    required property string screenName

    readonly property int padding: root.frame + Appearance.spacing.between
    readonly property int available: root.width - 2 * Appearance.spacing.between
    // The size an item's part grows from and shrinks to, around its center.
    readonly property real absentShare: 0.4

    Top {
        x: Appearance.spacing.between
        y: root.padding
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
        y: root.height - root.padding - bottomZone.length
        available: root.available
        screenName: root.screenName
        bar: root
    }
}
