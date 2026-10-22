pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.components.motion

// What a person holds: while `held` it grows to Physics.grabScale and turns
// translucent to Physics.grabOpacity over a blurred copy of `under`, on one
// spring, and it stretches with `velocity`. Its content goes in
// `contentItem`, which fills it, and its shape bounds the copy. While it is
// held, `under` is drawn here with a hole of that shape, so only the copy
// shows through it.
Item {
    id: root

    property bool held: false
    // Beneath the item and not holding it; null for nothing to blur.
    property Item under: null
    // In px/s.
    property point velocity: Qt.point(0, 0)

    readonly property real progress: grip.value
    readonly property Item contentItem: fill
    default property alias content: fill.data

    readonly property int _blur: Physics.Regular
    readonly property bool _drawsUnder: root.under !== null && root.progress > 0
    // Room around the item for the blur to spread into before the shape cuts
    // it, so its edge does not fade.
    readonly property int _room: blurItem.radius
    readonly property point _underAt: root.under ? root._origin(root.x, root.y) : Qt.point(0, 0)

    function _origin(x, y) {
        return root.mapFromItem(root.under, 0, 0);
    }

    // The part of `under` the grown item and its room cover, about its center.
    function _covered(x, y, width, height, scale) {
        const roomWidth = (width + 2 * root._room) * scale;
        const roomHeight = (height + 2 * root._room) * scale;
        const corner = root.mapToItem(root.under, (width - roomWidth) / 2, (height - roomHeight) / 2);
        return Qt.rect(corner.x, corner.y, roomWidth, roomHeight);
    }

    Spring {
        id: grip

        spec: Physics.grab
        target: root.held ? 1 : 0
    }

    Item {
        id: redrawn

        x: root._underAt.x
        y: root._underAt.y
        width: root.under?.width ?? 0
        height: root.under?.height ?? 0
        visible: root._drawsUnder
        layer.enabled: root._drawsUnder
        layer.effect: MultiEffect {
            maskEnabled: true
            maskInverted: true
            maskSource: hole
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
            autoPaddingEnabled: false
        }

        ShaderEffectSource {
            anchors.fill: parent
            sourceItem: root.under
            hideSource: root._drawsUnder
            live: root._drawsUnder
        }
    }

    // The shape as the item draws it, grown and stretched, over the area of
    // `under`.
    Item {
        id: holeShape

        x: redrawn.x
        y: redrawn.y
        width: redrawn.width
        height: redrawn.height

        Item {
            x: -redrawn.x
            y: -redrawn.y
            width: root.width
            height: root.height
            transform: Matrix4x4 {
                matrix: deform.matrix
            }

            Item {
                anchors.fill: parent
                scale: zoom.scale

                ShaderEffectSource {
                    anchors.fill: parent
                    anchors.margins: -root._room
                    sourceItem: fill
                    sourceRect: shape.sourceRect
                    live: root._drawsUnder
                }
            }
        }
    }

    ShaderEffectSource {
        id: hole

        width: holeShape.width
        height: holeShape.height
        sourceItem: holeShape
        hideSource: true
        visible: false
        live: root._drawsUnder
    }

    Deform {
        id: deform

        anchors.fill: parent
        velocity: root.velocity

        Zoom {
            id: zoom

            anchors.fill: parent
            progress: 1 - root.progress
            from: Physics.grabScale

            Blur {
                id: blurItem

                anchors.fill: parent
                anchors.margins: -root._room
                visible: root._drawsUnder
                progress: 1 - root.progress
                strength: root._blur
                extent: root.width
                mask: shape

                ShaderEffectSource {
                    anchors.fill: parent
                    sourceItem: root.under
                    sourceRect: root.under ? root._covered(root.x, root.y, root.width, root.height, zoom.scale) : Qt.rect(0, 0, 0, 0)
                    live: root._drawsUnder
                }
            }

            Fade {
                id: fill

                anchors.fill: parent
                progress: 1 - root.progress
                from: Physics.grabOpacity
            }

            ShaderEffectSource {
                id: shape

                anchors.fill: parent
                anchors.margins: -root._room
                sourceItem: fill
                sourceRect: Qt.rect(-root._room, -root._room, root.width + 2 * root._room, root.height + 2 * root._room)
                hideSource: false
                visible: false
                live: root._drawsUnder
            }
        }
    }
}
