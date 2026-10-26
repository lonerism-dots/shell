import QtQuick
import qs.components
import qs.modules.bar.top
import qs.modules.bar.center
import qs.modules.bar.bottom

// The panel's three zones: one from its top, one in its middle, one from its
// bottom, each a step from the panel's sides. The middle and bottom zones
// stand by the length they have now.
Item {
    id: root

    // The frame along the screen's top and bottom edges.
    required property int frame
    required property string screenName

    // Between the screen's ends and the zones that start at them: the frame,
    // then a step inside it.
    readonly property int padding: root.frame + Appearance.spacing.between
    // The width every zone gives its items.
    readonly property int available: root.width - 2 * Appearance.spacing.between

    Top {
        x: Appearance.spacing.between
        y: root.padding
        available: root.available
        screenName: root.screenName
    }

    Center {
        id: centerZone

        x: Appearance.spacing.between
        // Settled on a whole pixel, and off it by half of what the length still
        // has to change.
        y: Math.round((root.height - centerZone.implicitHeight) / 2) + (centerZone.implicitHeight - centerZone.length) / 2
        available: root.available
        screenName: root.screenName
    }

    Bottom {
        id: bottomZone

        x: Appearance.spacing.between
        y: root.height - root.padding - bottomZone.length
        available: root.available
        screenName: root.screenName
    }
}
