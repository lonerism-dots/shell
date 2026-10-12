pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects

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
