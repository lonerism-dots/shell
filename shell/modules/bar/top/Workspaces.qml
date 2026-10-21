pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.components.motion
import qs.modules.bar
import qs.services
import qs.utils

// A screen's workspaces in groups of `[workspaces] shown`: 1 to shown, then
// shown + 1 to 2 shown and on, up to `total` when it is above 0, showing the
// group that holds the active one. Every workspace is a muted dot, one under
// another, sized by the width it is given; the active one is a pill as long as
// two dots, which pushes the others aside. A dot that comes or goes fades,
// grows or shrinks, and slides from or into the place of the one before it;
// the column's length follows. A click on a dot focuses its workspace.
// `[workspaces.dots] animation` picks how the pill moves: "worm" crawls to the
// new place, its leading end first; "expand" shrinks the old place back to a
// dot as the new one grows into the pill, on one spring each, so the column
// keeps its length.
BarItem {
    id: root

    // The place of a dot, as a share of the width given; an inactive one is
    // drawn smaller inside it.
    readonly property real dotShare: 10 / 16
    readonly property int dot: Pixels.fit(root.available * root.dotShare, root.available)
    // The ring between an inactive dot and its place, as a share of the place,
    // in whole pixels and at least one; the same on every side, so the dot
    // keeps the place's parity and stays centered and round.
    readonly property real ringShare: 0.1
    readonly property int _ring: Math.max(1, Math.round(root.dot * root.ringShare))
    readonly property int _inactive: root.dot - 2 * root._ring
    // Between neighbouring places.
    readonly property int gap: Appearance.spacing.inside
    // Two dots and the gap between them.
    readonly property int pill: 2 * root.dot + root.gap
    readonly property int _step: root.dot + root.gap

    // Nothing for any other `[workspaces] style`.
    readonly property int shown: Config.values.workspaces?.style === "dots" ? Math.max(0, Config.values.workspaces?.shown ?? 0) : 0
    // 0 for no limit.
    readonly property int total: Config.values.workspaces?.total ?? 0
    readonly property bool _expand: Config.values.workspaces?.dots?.animation === "expand"
    readonly property var _activeWorkspace: Compositor.workspaces.find(workspace => workspace.monitor === root.screenName && workspace.active)
    readonly property int _activeId: root._activeWorkspace?.id ?? 1
    readonly property int _first: root.shown > 0 ? Math.floor((root._activeId - 1) / root.shown) * root.shown : 0
    // The active one stays in view beyond `total`.
    readonly property int _last: root.total > 0 ? Math.min(root._first + root.shown, Math.max(root.total, root._activeId)) : root._first + root.shown
    // The workspaces in view, top to bottom.
    readonly property var _ids: Array.from({ length: root._last - root._first }, (_, index) => root._first + index + 1)
    readonly property int _active: root._ids.indexOf(root._activeId)

    // Where place `index` starts while the pill stands at `active`.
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
                readonly property real presence: arrival.value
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

                // A place that comes after the active one follows the one before
                // it, and one that goes follows the one after it, so they come
                // top down and go bottom up, one after another. The active
                // place and those before it come at once, with the pill.
                Spring {
                    id: arrival

                    spec: Physics.presence
                    target: place.index < root._ids.length
                        ? (place.index <= root._active ? 1 : places.itemAt(place.index - 1)?.presence ?? 1)
                        : (places.itemAt(place.index + 1)?.presence ?? 0)
                }

                Component.onCompleted: {
                    slide.jump();
                    growth.jump();
                    arrival.jump();
                }

                Fade {
                    anchors.fill: parent
                    progress: place.presence

                    Movement {
                        anchors.fill: parent
                        progress: place.presence
                        from: Qt.point(0, -root._step)

                        Morph {
                            readonly property point _center: Qt.point(place.width / 2, (root._expand ? place.height : root.dot) / 2)

                            progress: place.presence
                            from: Qt.rect(_center.x, _center.y, 0, 0)
                            to: Qt.rect(_center.x - place._width / 2, _center.y - place._length / 2, place._width, place._length)

                            Box {
                                anchors.fill: parent
                                color: Qt.rgba(
                                    Theme.content.tertiary.r + (Theme.content.primary.r - Theme.content.tertiary.r) * place._expansion,
                                    Theme.content.tertiary.g + (Theme.content.primary.g - Theme.content.tertiary.g) * place._expansion,
                                    Theme.content.tertiary.b + (Theme.content.primary.b - Theme.content.tertiary.b) * place._expansion,
                                    Theme.content.tertiary.a + (Theme.content.primary.a - Theme.content.tertiary.a) * place._expansion)
                            }
                        }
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

    // Where place `index` starts, each place before it as long as it is now and
    // as far as it is there.
    function _placeTop(index) {
        let top = 0;
        for (let other = 0; other < index; other++) {
            const place = places.itemAt(other);
            top += (place?.presence ?? 1) * ((place?.height ?? root.dot) + root.gap);
        }
        return top;
    }
}
