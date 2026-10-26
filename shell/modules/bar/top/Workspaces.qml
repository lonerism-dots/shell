pragma ComponentBehavior: Bound

import QtQuick
import qs.components.motion
import qs.components
import qs.modules.bar
import qs.services

BarItem {
    id: root

    // Of the width given.
    readonly property real dotShare: 10 / 16
    // The margin rounds half down, so a tie gives the longer dot.
    readonly property int dot: root.available - 2 * Math.ceil(root.available * (1 - root.dotShare) / 2 - 0.5)
    // Of the place; whole and equal on every side, so the dot stays centered.
    readonly property real ringShare: 0.1
    readonly property int _ring: Math.max(1, Math.round(root.dot * root.ringShare))
    readonly property int _inactive: root.dot - 2 * root._ring
    readonly property int gap: Appearance.spacing.inside
    readonly property int pill: 2 * root.dot + root.gap
    readonly property int _step: root.dot + root.gap
    // The room the mark takes beyond one place.
    readonly property int _extra: root.pill - root.dot
    // The size a place grows from and shrinks to, of its own, around its
    // center.
    readonly property real absentShare: 0.4

    readonly property int shown: Config.values.workspaces?.style === "dots" ? Math.max(0, Config.values.workspaces?.shown ?? 0) : 0
    // 0 for no limit.
    readonly property int total: Config.values.workspaces?.total ?? 0
    readonly property bool _expand: Config.values.workspaces?.dots?.animation === "expand"
    readonly property var _activeWorkspace: Compositor.workspaces.find(workspace => workspace.monitor === root.screenName && workspace.active)
    readonly property int _activeId: root._activeWorkspace?.id ?? 1
    readonly property int _first: root.shown > 0 ? Math.floor((root._activeId - 1) / root.shown) * root.shown : 0
    // The active one stays in view beyond `total`.
    readonly property int _last: root.total > 0 ? Math.min(root._first + root.shown, Math.max(root.total, root._activeId)) : root._first + root.shown
    readonly property var _ids: Array.from({ length: root._last - root._first }, (_, index) => root._first + index + 1)
    readonly property int _active: root._ids.indexOf(root._activeId)

    // The mark takes its room on the side it came from, so the place it goes
    // to stays where it is.
    property bool _cameDown: false
    property int _previous: -1

    on_ActiveChanged: {
        if (root._previous >= 0 && root._active >= 0 && root._active !== root._previous) {
            const down = root._active > root._previous;
            // Turning, the ends swap, so the front is always the end facing the
            // new place and never goes back through the mark.
            if (down !== root._cameDown) {
                const frontAt = front.value;
                const frontSpeed = front.velocity;
                front.launch(back.value, back.velocity);
                back.launch(frontAt, frontSpeed);
            }
            root._cameDown = down;
        }
        root._previous = root._active;
    }

    Component.onCompleted: root._previous = root._active

    function _top(index) {
        return index * root._step + (index > root._active || (index === root._active && root._cameDown) ? root._extra : 0);
    }

    implicitWidth: root.shown > 0 ? root.available : 0
    implicitHeight: Math.max(0, length.value)

    Animatable {
        id: length

        to: root._ids.length > 0 ? root._ids.length * root._step - root.gap + root._extra : 0
    }

    // The mark's ends for "caterpillar": the front leads to the far end of the
    // new place, the back follows to the near one.
    Animatable {
        id: front

        to: root._active * root._step + (root._cameDown ? root.pill : 0)
        spring: Motion.quick
    }

    Animatable {
        id: back

        to: root._active * root._step + (root._cameDown ? 0 : root.pill)
    }

    Morph {
        to: Qt.rect(Math.round((root.width - root.dot) / 2), 0, 0, 0)
        spring: null

        Repeater {
            model: root.shown

            delegate: Morph {
                id: place

                required property int index

                readonly property bool present: place.index < root._ids.length
                readonly property bool active: place.index === root._active
                // How much of the place fits inside the column, from 0 to 1, so
                // it comes and goes with the column's length and never outside
                // it.
                readonly property real _fit: Math.max(0, Math.min(1, 2 * (length.value - slot.value - root._ring - root._inactive / 2) / root._inactive))
                // How much of the place the mark covers, from 0 to 1: the place
                // goes into the mark as far as it is covered, so a resting mark
                // holds no place under it.
                readonly property real _dotTop: slot.value + root._ring
                readonly property real _covered: mark.visible ? Math.max(0, Math.min(1, (Math.min(place._dotTop + root._inactive, mark._end) - Math.max(place._dotTop, mark._start)) / root._inactive)) : 0
                readonly property real _share: Math.max(root.absentShare, place._fit) * (1 - place._covered)
                readonly property real _width: root._inactive + (root.dot - root._inactive) * growth.value
                readonly property real _height: root._inactive + (root.pill - root._inactive) * growth.value
                readonly property real _x: root._ring * (1 - growth.value)
                readonly property real _y: slot.value + root._ring + (place.index * root._step - slot.value - root._ring) * growth.value

                to: Qt.rect(
                    place._x + place._width * (1 - place._share) / 2,
                    place._y + place._height * (1 - place._share) / 2,
                    place._width * place._share,
                    place._height * place._share)
                spring: null
                color: root._expand && place.active ? Theme.content.primary : Theme.content.tertiary
                opacity: Math.max(0, (place._fit - root.absentShare) / (1 - root.absentShare))

                Animatable {
                    id: slot

                    to: root._top(place.index)
                }

                // 1 while the place is the mark for "expand".
                Animatable {
                    id: growth

                    to: root._expand && place.active ? 1 : 0
                }

                MouseArea {
                    anchors.centerIn: parent
                    width: root.width
                    height: parent.height + root.gap
                    enabled: place.present
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Compositor.focusWorkspace(root._ids[place.index])
                }
            }
        }

        Morph {
            id: mark

            z: 1
            visible: !root._expand && root._active >= 0
            // Its leading end moves faster than the column grows, so both ends
            // stay inside the column.
            readonly property real _start: Math.min(Math.min(front.value, back.value), length.value - root.dot)
            readonly property real _end: Math.min(Math.max(front.value, back.value), length.value)

            to: Qt.rect(0, _start, root.dot, Math.max(root.dot, _end - _start))
            spring: null
            color: Theme.content.primary
        }
    }
}
