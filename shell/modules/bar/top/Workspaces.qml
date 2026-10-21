pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.components.motion
import qs.modules.bar
import qs.services
import qs.utils

// A screen's workspaces in groups of `[workspaces] count`: 1 to count, then
// count + 1 to 2 count and on, showing the group that holds the active one.
// Every workspace is a muted dot, one under another, sized by the width it is
// given; the active one is a pill as long as two dots, which pushes the others
// aside. A click
// on a dot focuses its workspace. `[workspaces.dots] animation` picks how the
// pill moves: "worm" crawls to the new place, its leading end first; "expand"
// shrinks the old place back to a dot as the new one grows into the pill, on
// one spring each, so the column keeps its length.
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
    readonly property int count: Config.values.workspaces?.style === "dots" ? Config.values.workspaces?.count ?? 0 : 0
    readonly property bool _expand: Config.values.workspaces?.dots?.animation === "expand"
    readonly property var _activeWorkspace: Compositor.workspaces.find(workspace => workspace.monitor === root.screenName && workspace.active)
    readonly property int _activeId: root._activeWorkspace?.id ?? 1
    readonly property int _first: root.count > 0 ? Math.floor((root._activeId - 1) / root.count) * root.count : 0
    // 0 to count - 1 within the group in view.
    readonly property int _active: root._activeId - 1 - root._first

    // Where place `index` starts while the pill stands at `active`.
    function _top(index, active) {
        return index * root._step + (index > active ? root.pill - root.dot : 0);
    }

    implicitWidth: root.count > 0 ? root.available : 0
    implicitHeight: root.count > 0 ? (root.count - 1) * root._step + root.pill : 0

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

            model: root.count

            delegate: Item {
                id: place

                required property int index

                // 1 for the active place, 0 for the others.
                readonly property real _expansion: root._expand ? growth.value : 0

                y: root._expand ? root._expandedTop(place.index) : slide.value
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

                Box {
                    // Not anchors.centerIn: it rounds the offset and misses
                    // changes of this box's own size.
                    x: (place.width - width) / 2
                    y: (place.height - height) / 2
                    width: root._inactive + (root.dot - root._inactive) * place._expansion
                    height: place.height - (root.dot - root._inactive) * (1 - place._expansion)
                    color: Qt.rgba(
                        Theme.content.tertiary.r + (Theme.content.primary.r - Theme.content.tertiary.r) * place._expansion,
                        Theme.content.tertiary.g + (Theme.content.primary.g - Theme.content.tertiary.g) * place._expansion,
                        Theme.content.tertiary.b + (Theme.content.primary.b - Theme.content.tertiary.b) * place._expansion,
                        Theme.content.tertiary.a + (Theme.content.primary.a - Theme.content.tertiary.a) * place._expansion)
                }

                MouseArea {
                    anchors.centerIn: parent
                    width: root.width
                    height: parent.height + root.gap
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Compositor.focusWorkspace(root._first + place.index + 1)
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

    // Where place `index` starts for "expand", each place before it as long as
    // its growth makes it.
    function _expandedTop(index) {
        let top = 0;
        for (let other = 0; other < index; other++)
            top += (places.itemAt(other)?.height ?? root.dot) + root.gap;
        return top;
    }
}
