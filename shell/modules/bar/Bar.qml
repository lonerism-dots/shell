import QtQuick
import qs.components
import qs.components.motion
import qs.modules.bar.top
import qs.modules.bar.center
import qs.modules.bar.bottom

// The panel's three zones: one from its top, one in its middle, one from its
// bottom. The middle and bottom zones ride on `motion` to their places when
// their height changes; a change of the panel's height moves them at once.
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
        id: center

        x: root._center(implicitWidth)
        y: centerPlace.value
        motion: root.motion
    }

    Bottom {
        id: bottom

        x: root._center(implicitWidth)
        y: bottomPlace.value
        motion: root.motion
    }

    Spring {
        id: centerPlace

        spec: root.motion
        target: Math.round((root.height - center.implicitHeight) / 2)
    }

    Spring {
        id: bottomPlace

        spec: root.motion
        target: root.height - root.padding - bottom.implicitHeight
    }

    onHeightChanged: {
        centerPlace.jump();
        bottomPlace.jump();
    }
}
