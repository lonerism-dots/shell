pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.components
import qs.services

Item {
    id: root

    property int orientation: Qt.Vertical
    property string screenName: ""
    // Along the bar, the room the edges it runs between take at its start
    // and at its end.
    property real startInset: 0
    property real endInset: 0
    // Each in order along the bar.
    property list<BarItem> start
    property list<BarItem> center
    property list<BarItem> end

    readonly property bool _vertical: root.orientation === Qt.Vertical
    readonly property real _length: root._vertical ? root.height : root.width
    readonly property int _margin: Appearance.spacing.regular
    readonly property int _available: (root._vertical ? root.width : root.height) - 2 * root._margin

    readonly property real _startEdge: startStack.along + startStack.length
    readonly property real _endEdge: Math.max(root._startEdge, endStack.along)
    readonly property real _between: (root._startEdge + root._endEdge) / 2
    readonly property int _fadingEdgeLength: Appearance.scaled(16)

    function _stop(along) {
        return root._length > 0 ? along / root._length : 0;
    }

    Stack {
        id: startStack

        readonly property real along: root.startInset + root._margin

        x: root._vertical ? root._margin : startStack.along
        y: root._vertical ? startStack.along : root._margin
        orientation: root.orientation
        available: root._available
        screenName: root.screenName
        items: root.start
    }

    Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: fadingEdges
            // Follows the mask's alpha on a smoothstep curve.
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        Stack {
            id: centerStack

            // Settled on a whole pixel, and off it by half of what the length
            // still has to change.
            readonly property real along: Math.round((root._length - centerStack.settledLength) / 2) + (centerStack.settledLength - centerStack.length) / 2

            x: root._vertical ? root._margin : centerStack.along
            y: root._vertical ? centerStack.along : root._margin
            orientation: root.orientation
            available: root._available
            screenName: root.screenName
            items: root.center
        }
    }

    Stack {
        id: endStack

        readonly property real along: root._length - root.endInset - root._margin - endStack.length

        x: root._vertical ? root._margin : endStack.along
        y: root._vertical ? endStack.along : root._margin
        orientation: root.orientation
        available: root._available
        screenName: root.screenName
        items: root.end
    }

    Rectangle {
        id: fadingEdges

        anchors.fill: parent
        visible: false
        layer.enabled: true

        gradient: Gradient {
            orientation: root._vertical ? Gradient.Vertical : Gradient.Horizontal

            GradientStop {
                position: root._stop(root._startEdge)
                color: "transparent"
            }
            GradientStop {
                position: root._stop(Math.min(root._startEdge + root._fadingEdgeLength, root._between))
                color: Theme.content.primary
            }
            GradientStop {
                position: root._stop(Math.max(root._endEdge - root._fadingEdgeLength, root._between))
                color: Theme.content.primary
            }
            GradientStop {
                position: root._stop(root._endEdge)
                color: "transparent"
            }
        }
    }
}
