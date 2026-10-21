pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects

// Brings the item into focus: at progress 0 it is blurred by `radius`, at 1 it
// is sharp. Progress beyond 0..1 is ignored.
Item {
    id: root

    required property real progress
    property int radius: 0

    readonly property real _blur: 1 - Math.max(0, Math.min(1, root.progress))

    layer.enabled: root._blur > 0 && root.radius > 0
    layer.effect: MultiEffect {
        autoPaddingEnabled: false
        blurEnabled: true
        blur: root._blur
        blurMax: root.radius
    }
}
