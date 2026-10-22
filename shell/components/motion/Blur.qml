pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.components.motion

// Brings the item into focus: at progress 0 its edges fade over the share of
// `extent` its `strength` gives, at 1 it is sharp. Progress beyond 0..1 is
// ignored.
Item {
    id: root

    required property real progress
    property int strength: Physics.Regular
    property real extent: Math.min(root.width, root.height)

    // MultiEffect fades an edge over about blurMax / 2, measured from blurMax 8
    // to 32.
    readonly property int radius: 2 * Math.round(Physics.blur[root.strength] * root.extent)

    readonly property real _blur: 1 - Math.max(0, Math.min(1, root.progress))

    layer.enabled: root._blur > 0 && root.radius > 0
    layer.effect: MultiEffect {
        blurEnabled: true
        blur: root._blur
        blurMax: root.radius
    }
}
