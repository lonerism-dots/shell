pragma ComponentBehavior: Bound

import QtQuick
import qs.components.motion
import qs.components
import qs.modules.bar
import qs.services

// #TODO(scratchpad) Add a scratchpad view.
// Toggle: click the active dot, or a Hyprland keybinding; the same action
// exits.
// On enter: the dots shrink, grow more transparent and blur; the mark moves to
// the start of the dots.
// Open question: one special workspace, or one per regular workspace?

// #TODO Add [bar] workspacesEmpty = "show" | "hide" | "dim":
// "show" - all workspaces, as now (default);
// "hide" - only occupied workspaces and the active one;
// "dim"  - all workspaces, empty ones dimmed.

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
    readonly property int gap: Appearance.spacing.small
    readonly property int pill: 2 * root.dot + root.gap
    readonly property int _step: root.dot + root.gap
    readonly property int _extra: root.pill - root.dot

    readonly property int _maxShown: 20
    readonly property string _style: Config.value("bar.workspacesStyle", {
        choices: ["dots"]
    }) ?? ""
    readonly property int _shownInStyle: Config.value("bar.workspacesShown", {
        whole: true,
        min: 0,
        max: root._maxShown
    }) ?? 0
    readonly property int shown: root._style === "dots" ? root._shownInStyle : 0
    // 0 for no limit.
    readonly property int total: Config.value("bar.workspacesTotal", {
        whole: true,
        min: 0
    }) ?? 0
    readonly property bool _expand: Config.value("bar.workspacesDotsAnimation", {
        choices: ["caterpillar", "expand"]
    }) === "expand"
    readonly property bool _urgentHighlight: Config.value("bar.workspacesUrgentHighlight") ?? true
    readonly property var _activeWorkspace: Compositor.workspaces.find(workspace => workspace.monitor === root.screenName && workspace.active)
    readonly property int _activeId: root._activeWorkspace?.id ?? 1
    readonly property int _first: root.shown > 0 ? Math.floor((root._activeId - 1) / root.shown) * root.shown : 0
    // The active one stays in view beyond `total`.
    readonly property int _last: root.total > 0 ? Math.min(root._first + root.shown, Math.max(root.total, root._activeId)) : root._first + root.shown
    readonly property var _ids: Array.from({
        length: root._last - root._first
    }, (_, index) => root._first + index + 1)
    readonly property int _active: root._ids.indexOf(root._activeId)
    readonly property var _urgentIds: root._urgentHighlight ? Compositor.workspaces.filter(workspace => workspace.urgent).map(workspace => workspace.id) : []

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

    // The room the mark takes beyond a dot, before the dot at `index`. A
    // swallowed dot waits in the middle, to come out alike to either side.
    function _extraBefore(index, swallowed) {
        if (swallowed)
            return Math.floor(root._extra / 2);
        return index > root._active || (index === root._active && root._cameDown) ? root._extra : 0;
    }

    // A rect in the bar's own axes: along it and across it.
    function _rect(along, across, alongSize, acrossSize) {
        return root._vertical ? Qt.rect(across, along, acrossSize, alongSize) : Qt.rect(along, across, alongSize, acrossSize);
    }

    readonly property bool _vertical: root.orientation === Qt.Vertical
    // Along the bar, what the dots and the mark's room open now.
    readonly property real _length: dots.length + root._extra * dots.presence
    readonly property real _settled: root._ids.length > 0 ? dots.settledLength + root._extra : 0
    // Where the open part starts along the item, so it stays in the middle
    // while the item's place grows or shrinks to it.
    readonly property real _lead: (root._settled - root._length) / 2
    readonly property real _across: root._vertical ? root.width : root.height

    present: root.shown > 0 && root._ids.length > 0
    implicitWidth: root._vertical ? (root.shown > 0 ? root.available : 0) : root._settled
    implicitHeight: root._vertical ? root._settled : (root.shown > 0 ? root.available : 0)

    Stack {
        id: dots

        x: root._vertical ? 0 : root._lead
        y: root._vertical ? root._lead : 0
        orientation: root.orientation
        available: root.available
        screenName: root.screenName
        spacing: root.gap
        // A place on the page, so a dot stays when the page changes.
        model: Array.from({
            length: root._ids.length
        }, (_, index) => index)
        // Holds the dot's room; the dot itself is drawn in the shape, which
        // joins only its own children.
        delegate: BarItem {
            id: slot

            required property int modelData

            implicitWidth: root.dot
            implicitHeight: root.dot

            Morph {
                id: drawn

                parent: shape

                readonly property int index: slot.modelData
                readonly property bool active: drawn.index === root._active
                readonly property bool urgent: root._urgentIds.includes(root._ids[drawn.index])
                readonly property real _top: slot.offset + extra.value
                readonly property real _inactiveStart: drawn._top + root._ring
                readonly property real _inactiveEnd: drawn._inactiveStart + root._inactive
                // From 0 to 1; a covered dot goes into the mark.
                readonly property real _covered: mark.visible ? Math.max(0, Math.min(1, (Math.min(drawn._inactiveEnd, mark._end) - Math.max(drawn._inactiveStart, mark._start)) / root._inactive)) : 0
                // By edges: _covered can miss 1 by rounding.
                readonly property bool _inside: mark.visible && mark._start <= drawn._inactiveStart && drawn._inactiveEnd <= mark._end
                readonly property bool _swallowed: drawn.active && drawn._inside
                readonly property real _share: slot.presenceScale * (1 - drawn._covered)
                readonly property real _alongSize: root._inactive + (root.pill - root._inactive) * growth.value
                readonly property real _acrossSize: root._inactive + (root.dot - root._inactive) * growth.value
                // Grown, it starts where the mark's room does.
                readonly property real _along: drawn._inactiveStart - (extra.value + root._ring) * growth.value
                readonly property real _acrossAt: root._ring * (1 - growth.value)

                to: root._rect(drawn._along + drawn._alongSize * (1 - drawn._share) / 2, drawn._acrossAt + drawn._acrossSize * (1 - drawn._share) / 2, drawn._alongSize * drawn._share, drawn._acrossSize * drawn._share)
                spring: null
                color: drawn.urgent ? Theme.critical.fill : root._expand && drawn.active ? Theme.content.active : Theme.content.tertiary
                opacity: slot.presence

                Animatable {
                    id: extra

                    to: root._extraBefore(drawn.index, drawn._swallowed)
                }

                Animatable {
                    id: growth

                    to: root._expand && drawn.active ? 1 : 0
                }

                MouseArea {
                    anchors.centerIn: parent
                    width: root._vertical ? root.width : parent.width + root.gap
                    height: root._vertical ? parent.height + root.gap : root.height
                    enabled: slot.enabled && drawn._covered < 1
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Compositor.focusWorkspace(root._ids[drawn.index])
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

        to: root._rect(root._lead, Math.round((root._across - root.dot) / 2), 0, 0)
        spring: null

        Morph {
            id: mark

            z: 1
            visible: !root._expand && root._active >= 0
            // The front outruns the dots' growth; both ends stay in it.
            readonly property real _start: Math.min(Math.min(front.value, back.value), root._length - root.dot)
            readonly property real _end: Math.min(Math.max(front.value, back.value), root._length)

            to: root._rect(mark._start, 0, Math.max(root.dot, mark._end - mark._start), root.dot)
            spring: null
            color: root._urgentIds.includes(root._activeId) ? Theme.critical.fill : Theme.content.active

            // #TODO(scratchpad) Toggle the scratchpad view.
            MouseArea {
                anchors.centerIn: parent
                width: root._vertical ? root.width : parent.width + root.gap
                height: root._vertical ? parent.height + root.gap : root.height
                cursorShape: Qt.PointingHandCursor
            }
        }
    }
}
