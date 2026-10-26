pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.components.motion
import qs.components.motion.presets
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

    function _top(index, active) {
        return index * root._step + (index > active ? root.pill - root.dot : 0);
    }

    implicitWidth: root.shown > 0 ? root.available : 0
    implicitHeight: {
        let length = places.count > 0 ? root._placeTop(places.count) - root.gap : 0;
        if (!root._expand && length > 0)
            length += root.pill - root.dot;
        return Math.max(0, length);
    }

    // The pill's ends for "worm".
    Spring {
        id: head

        spec: Physics.defaultSpatial
        target: root._top(root._active, root._active)
    }

    Spring {
        id: tail

        spec: Physics.defaultSpatial
        target: root._top(root._active, root._active) + root.pill
    }

    // The end facing the new place leads; the other one trails.
    on_ActiveChanged: {
        const down = head.target + root.pill / 2 > (head.value + tail.value) / 2;
        head.spec = down ? Physics.trail : Physics.defaultSpatial;
        tail.spec = down ? Physics.defaultSpatial : Physics.trail;
    }

    Component.onCompleted: {
        head.jump();
        tail.jump();
    }

    Item {
        x: Math.round((root.width - root.dot) / 2)
        width: root.dot

        Repeater {
            id: places

            model: root.shown

            delegate: Item {
                id: place

                required property int index

                // 1 for the active place, 0 for the others.
                readonly property real _expansion: root._expand ? growth.value : 0
                // 1 for a place with a workspace, 0 for the others.
                readonly property real presence: arrival.progress
                readonly property real _length: root._expand ? place.height - (root.dot - root._inactive) * (1 - place._expansion) : root._inactive
                readonly property real _width: root._inactive + (root.dot - root._inactive) * place._expansion

                // For "worm", less the places before it that are not there.
                y: root._expand ? root._placeTop(place.index) : slide.value - (place.index * root._step - root._placeTop(place.index))
                width: root.dot
                height: root.dot + (root.pill - root.dot) * place._expansion

                Spring {
                    id: slide

                    spec: Physics.defaultSpatial
                    target: root._top(place.index, root._active)
                }

                Spring {
                    id: growth

                    spec: Physics.growth
                    target: place.index === root._active ? 1 : 0
                }

                Component.onCompleted: {
                    slide.jump();
                    growth.jump();
                }

                // Past the active place, each comes after the one above it and
                // goes after the one below it.
                Presence {
                    id: arrival

                    anchors.fill: parent
                    target: place.index < root._ids.length
                        ? (place.index <= root._active ? 1 : places.itemAt(place.index - 1)?.presence ?? 1)
                        : (places.itemAt(place.index + 1)?.presence ?? 0)
                    from: Qt.point(0, -root._step)

                    Box {
                        x: (place.width - width) / 2
                        y: ((root._expand ? place.height : root.dot) - height) / 2
                        width: place._width
                        height: place._length
                        color: Qt.rgba(
                            Theme.content.tertiary.r + (Theme.content.primary.r - Theme.content.tertiary.r) * place._expansion,
                            Theme.content.tertiary.g + (Theme.content.primary.g - Theme.content.tertiary.g) * place._expansion,
                            Theme.content.tertiary.b + (Theme.content.primary.b - Theme.content.tertiary.b) * place._expansion,
                            Theme.content.tertiary.a + (Theme.content.primary.a - Theme.content.tertiary.a) * place._expansion)
                    }
                }

                MouseArea {
                    anchors.centerIn: parent
                    width: root.width
                    height: parent.height + root.gap
                    enabled: place.index < root._ids.length
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Compositor.focusWorkspace(root._ids[place.index])
                }
            }
        }

        // Between the two ends whichever way round they are, and never
        // shorter than a dot, so the pill can shrink to a dot but not vanish.
        Box {
            visible: !root._expand

            readonly property real _length: Math.max(root.dot, Math.abs(tail.value - head.value))

            y: (head.value + tail.value - _length) / 2
            width: root.dot
            height: _length
            color: Theme.content.primary
        }
    }

    function _placeTop(index) {
        let top = 0;
        for (let other = 0; other < index; other++) {
            const place = places.itemAt(other);
            top += (place?.presence ?? 1) * ((place?.height ?? root.dot) + root.gap);
        }
        return top;
    }
}
