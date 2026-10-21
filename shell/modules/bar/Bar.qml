import QtQuick
import qs.components
import qs.components.motion
import qs.modules.bar.top
import qs.modules.bar.center
import qs.modules.bar.bottom

// The panel's three zones: one from its top, one in its middle, one from its
// bottom.
Item {
    id: root

    // The frame along the screen's top and bottom edges.
    required property int frame
    required property string screenName

    // Between the screen's ends and the zones that start at them: the frame,
    // then a step inside it.
    readonly property int padding: root.frame + Appearance.spacing.between
    readonly property var motion: Physics.defaultSpatial

    function _center(width) {
        return Math.round((root.width - width) / 2);
    }

    Top {
        x: root._center(implicitWidth)
        y: root.padding
        motion: root.motion
        screenName: root.screenName
    }

    Center {
        x: root._center(implicitWidth)
        y: Math.round((root.height - implicitHeight) / 2)
        motion: root.motion
    }

    Bottom {
        x: root._center(implicitWidth)
        y: root.height - root.padding - implicitHeight
        motion: root.motion
    }
}
