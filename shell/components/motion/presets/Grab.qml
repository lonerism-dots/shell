import QtQuick
import qs.components.motion

// What a person holds: while `held` it grows to Physics.grabScale and turns
// translucent to Physics.grabOpacity over a blurred copy of `under`, on one
// spring, and it stretches with `velocity`. Its content goes in
// `contentItem`, which fills it, and its shape bounds the copy.
Item {
    id: root

    property bool held: false
    // Beneath the item and not holding it; null for nothing to blur.
    property Item under: null
    // What `under` stands on, drawn opaque beneath the copy so `under` itself
    // does not show through it.
    property color behind: "transparent"
    // In px/s.
    property point velocity: Qt.point(0, 0)

    readonly property real progress: grip.value
    readonly property Item contentItem: fill
    default property alias content: fill.data

    readonly property int _blur: Physics.Regular
    readonly property real _scale: 1 + (Physics.grabScale - 1) * root.progress
    // Room around the item for the blur to spread into before the shape cuts
    // it, so its edge does not fade.
    readonly property int _room: blurItem.radius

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

    Deform {
        anchors.fill: parent
        velocity: root.velocity

        Zoom {
            anchors.fill: parent
            progress: 1 - root.progress
            from: Physics.grabScale

            Blur {
                id: blurItem

                anchors.fill: parent
                anchors.margins: -root._room
                visible: root.under !== null && root.progress > 0
                progress: 1 - root.progress
                strength: root._blur
                extent: root.width
                mask: shape

                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(root.behind.r, root.behind.g, root.behind.b, 1)
                }

                ShaderEffectSource {
                    anchors.fill: parent
                    sourceItem: root.under
                    sourceRect: root.under ? root._covered(root.x, root.y, root.width, root.height, root._scale) : Qt.rect(0, 0, 0, 0)
                    live: root.progress > 0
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
                live: root.progress > 0
            }
        }
    }
}
