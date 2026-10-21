pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.components
import qs.components.motion
import qs.modules.bar
import qs.services

// The connection as an icon as wide as it is given: a cable for wired, for wifi
// a full fan in tertiary with the part the signal reaches shown over it, a fan
// with a cross without the internet, and a crossed fan without a connection.
BarItem {
    id: root

    readonly property int size: root.available
    readonly property bool _strengthShown: Network.kind === "wifi" && Network.online

    implicitWidth: root.size
    implicitHeight: root.size

    component Style: Appearance.IconStyle {
        size: root.size
        weight: Appearance.type.weight.regular
    }

    Icon {
        visible: !root._strengthShown
        name: Network.kind === "wired" ? "cable" : Network.kind === "wifi" ? "signal_wifi_bad" : "signal_wifi_off"
        style: Style {
            color: Theme.content.secondary
        }
    }

    Icon {
        visible: root._strengthShown
        name: "signal_wifi_4_bar"
        style: Style {
            color: Theme.content.tertiary
        }
    }

    Icon {
        id: fullFan

        visible: false
        name: "signal_wifi_4_bar"
        style: Style {
            color: Theme.content.secondary
        }
    }

    FontMetrics {
        id: fanMetrics

        font: fullFan.font
    }

    // The fan's point and its length, from where the glyph is drawn.
    readonly property rect _glyph: fanMetrics.tightBoundingRect("signal_wifi_4_bar")
    readonly property point _point: Qt.point(root._glyph.x + root._glyph.width / 2, fullFan.baselineOffset + root._glyph.y + root._glyph.height)

    Spring {
        id: reach

        spec: Physics.defaultSpatial
        target: Network.strength * root._glyph.height
    }

    Component.onCompleted: reach.jump()

    Item {
        id: reveal

        width: root.size
        height: root.size
        visible: false

        Box {
            x: root._point.x - reach.value
            y: root._point.y - reach.value
            width: 2 * reach.value
            height: 2 * reach.value
            radius: reach.value
            color: Theme.content.secondary
        }
    }

    ShaderEffectSource {
        id: revealMask

        sourceItem: reveal
        hideSource: true
        visible: false
    }

    MultiEffect {
        visible: root._strengthShown
        anchors.fill: parent
        source: fullFan
        maskEnabled: true
        maskSource: revealMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }
}
