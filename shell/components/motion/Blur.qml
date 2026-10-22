pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.components.motion

// Brings the item into focus: at progress 0 its edges fade over the share of
// `extent` its `strength` gives, at 1 it is sharp. Progress beyond 0..1 is
// ignored. A `mask` keeps the item only where the mask is opaque.
Item {
    id: root

    required property real progress
    property int strength: Physics.Regular
    property real extent: Math.min(root.width, root.height)
    property Item mask: null

    // MultiEffect fades an edge over about blurMax / 2, measured from blurMax 8
    // to 32.
    readonly property int radius: 2 * Math.round(Physics.blur[root.strength] * root.extent)

    readonly property real _blur: 1 - Math.max(0, Math.min(1, root.progress))

    layer.enabled: root._blur > 0 && root.radius > 0
    layer.effect: MultiEffect {
        blurEnabled: true
        blur: root._blur
        blurMax: root.radius
        maskEnabled: root.mask !== null
        maskSource: root.mask
        // Together they make the mask follow its alpha, smoothstep(0, 1, a),
        // so the antialiased edge stays as soft as the mask's.
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
        // The mask fits the effect's output, which padding would make larger
        // than the item.
        autoPaddingEnabled: root.mask === null
    }
}
