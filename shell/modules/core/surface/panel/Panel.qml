import QtQuick
import qs.modules.core.surface

Item {
    id: root

    // Where a panel stands, named relative to [surface] orientation.
    enum Edge {
        Start,
        All
    }

    required property Surface surface
    property int edge: Panel.All
    property real thickness: 0

    // How far it reaches in from each edge: top, right, bottom, left.
    readonly property vector4d insets: root.surface.edgesOf(root.edge).times(root.thickness)
    readonly property vector2d ends: root.surface.endsOf(root.edge)
    readonly property real shown: root.surface.shown
    readonly property rect _place: root.surface.placeOf(root.edge, root.thickness)

    x: root._place.x
    y: root._place.y
    width: root._place.width
    height: root._place.height

    transform: Translate {
        x: (root.insets.y - root.insets.w) * (1 - root.shown)
        y: (root.insets.z - root.insets.x) * (1 - root.shown)
    }
}
