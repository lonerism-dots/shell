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
    readonly property int _extra: root.pill - root.dot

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

    // The mark takes its room on the side it came from, so its target stays.
    property bool _cameDown: false
    property int _previous: -1

    on_ActiveChanged: {
        if (root._previous >= 0 && root._active >= 0 && root._active !== root._previous) {
            const down = root._active > root._previous;
            // Turning, the ends swap, so the front always faces the new place.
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

    // The room the mark takes beyond a dot, before the dot at `index`.
    function _extraBefore(index) {
        return index > root._active || (index === root._active && root._cameDown) ? root._extra : 0;
    }

    // The column the dots and the mark's room open.
    readonly property real _length: dots.length + root._extra * dots.presence

    present: root.shown > 0 && root._ids.length > 0
    implicitWidth: root.shown > 0 ? root.available : 0
    implicitHeight: root._ids.length > 0 ? dots.implicitHeight + root._extra : 0

    Zone {
        id: dots

        width: root.width
        available: root.available
        screenName: root.screenName
        bar: root.bar
        spacing: root.gap
        // A place on the page, so a dot stays when the page changes.
        model: Array.from({ length: root._ids.length }, (_, index) => index)
        // Holds the dot's room; the dot itself is drawn in the shape, which
        // joins only its own children.
        delegate: BarItem {
            id: slot

            required property int modelData

            implicitWidth: root.dot
            implicitHeight: root.dot

            Morph {
                id: place

                parent: shape

                readonly property int index: slot.modelData
                readonly property bool active: place.index === root._active
                readonly property real _top: slot.offset + extra.value
                // From 0 to 1; a covered place goes into the mark.
                readonly property real _covered: mark.visible ? Math.max(0, Math.min(1, (Math.min(place._top + root._ring + root._inactive, mark._end) - Math.max(place._top + root._ring, mark._start)) / root._inactive)) : 0
                readonly property real _share: (root.bar.absentShare + (1 - root.bar.absentShare) * slot.presence) * (1 - place._covered)
                readonly property real _width: root._inactive + (root.dot - root._inactive) * growth.value
                readonly property real _height: root._inactive + (root.pill - root._inactive) * growth.value
                readonly property real _x: root._ring * (1 - growth.value)
                // Grown, it starts where the mark's room does.
                readonly property real _y: place._top + root._ring - (extra.value + root._ring) * growth.value

                to: Qt.rect(
                    place._x + place._width * (1 - place._share) / 2,
                    place._y + place._height * (1 - place._share) / 2,
                    place._width * place._share,
                    place._height * place._share)
                spring: null
                color: root._expand && place.active ? Theme.content.primary : Theme.content.tertiary
                opacity: slot.presence

                Animatable {
                    id: extra

                    to: root._extraBefore(place.index)
                }

                Animatable {
                    id: growth

                    to: root._expand && place.active ? 1 : 0
                }

                MouseArea {
                    anchors.centerIn: parent
                    width: root.width
                    height: parent.height + root.gap
                    enabled: slot.enabled
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Compositor.focusWorkspace(root._ids[place.index])
                }
            }
        }
    }

    // The mark's ends for "caterpillar".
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
        id: shape

        to: Qt.rect(Math.round((root.width - root.dot) / 2), 0, 0, 0)
        spring: null

        Morph {
            id: mark

            z: 1
            visible: !root._expand && root._active >= 0
            // The front outruns the column's growth; both ends stay in it.
            readonly property real _start: Math.min(Math.min(front.value, back.value), root._length - root.dot)
            readonly property real _end: Math.min(Math.max(front.value, back.value), root._length)

            to: Qt.rect(0, _start, root.dot, Math.max(root.dot, _end - _start))
            spring: null
            color: Theme.content.primary
        }
    }
}
