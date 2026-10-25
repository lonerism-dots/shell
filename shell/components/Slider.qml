pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.components.motion
import qs.components.motion.presets
import qs.services
import qs.utils

// A value from 0 at the bottom to 1 at the top: a dot on a bar filled below
// it, in the colors of the active and the other workspaces. A press anywhere
// takes the dot, which follows the pointer on a spring; let go, it glides on
// and slows. `moved` gives every value it is taken or glides to.
// #TODO (osd): turn the value with the wheel, together with the OSD.
Item {
    id: root

    required property real value
    readonly property int dot: Appearance.scaled(18)
    readonly property int bar: Appearance.scaled(8)

    signal moved(real value)

    enum Motion {
        Resting,
        Held,
        Gliding
    }

    property int _motion: Slider.Resting

    readonly property int _bar: Pixels.fit(root.bar, root.dot)
    readonly property real _travel: Math.max(0, root.height - root.dot)
    readonly property real _shown: root._motion === Slider.Gliding ? glide.value : place.value
    // Values per second.
    readonly property real _velocity: root._motion === Slider.Gliding ? glide.velocity : place.velocity

    function _clamp(value) {
        return Math.max(0, Math.min(1, value));
    }

    function _valueAt(y) {
        return root._travel > 0 ? root._clamp(1 - (y - root.dot / 2) / root._travel) : 0;
    }

    implicitWidth: root.dot

    Spring {
        id: place

        spec: root._motion === Slider.Held ? Physics.fastSpatial : Physics.growth
        target: root._motion === Slider.Held ? root._valueAt(pointer.point.position.y) : root._clamp(root.value)
        onTargetChanged: {
            if (root._motion === Slider.Held)
                root.moved(place.target);
        }
    }

    Inertial {
        id: glide

        minimum: 0
        maximum: 1
        stopSpec: Physics.growth
        onValueChanged: {
            if (root._motion === Slider.Gliding)
                root.moved(root._clamp(glide.value));
        }
        onSettledChanged: {
            if (glide.settled && root._motion === Slider.Gliding) {
                place.launch(glide.value, 0);
                root._motion = Slider.Resting;
            }
        }
    }

    Connections {
        target: pointer

        function onActiveChanged() {
            if (pointer.active) {
                place.launch(root._shown, root._velocity);
                root._motion = Slider.Held;
                root.moved(place.target);
            } else {
                glide.jump(place.value);
                root._motion = Slider.Gliding;
                glide.fling(place.velocity);
                if (glide.settled) {
                    place.launch(glide.value, 0);
                    root._motion = Slider.Resting;
                }
            }
        }
    }

    Component.onCompleted: place.jump()

    Item {
        id: track

        anchors.fill: parent

        Box {
            id: barItem

            x: (root.width - width) / 2
            width: root._bar
            height: root.height
            color: Theme.content.tertiary
        }

        // The bar itself up to the value's share of its length.
        Item {
            clip: true
            y: (1 - root._clamp(root._shown)) * root.height
            width: root.width
            height: root.height - y

            Box {
                x: barItem.x
                y: -parent.y
                width: barItem.width
                height: barItem.height
                color: Theme.content.primary
            }
        }
    }

    Grab {
        x: (root.width - root.dot) / 2
        y: (1 - root._shown) * root._travel
        width: root.dot
        height: root.dot
        held: root._motion === Slider.Held
        under: track
        velocity: Qt.point(0, -root._velocity * root._travel)

        Box {
            anchors.fill: parent
            color: Theme.content.primary
        }
    }

    PointHandler {
        id: pointer

        acceptedButtons: Qt.LeftButton
    }
}
