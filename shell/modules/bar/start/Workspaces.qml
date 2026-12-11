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
    readonly property int _swallowInset: Appearance.scaled(1)
    readonly property real _swallowDepth: Math.min(1, 2 * root._swallowInset / root._inactive)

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
    readonly property string _emptyStyle: Config.value("bar.workspacesEmpty", {
        choices: ["show", "hide", "dim"]
    }) ?? "show"
    readonly property var _view: {
        const workspaces = Compositor.workspaces;
        const activeId = workspaces.find(workspace => workspace.monitor === root.screenName && workspace.active)?.id ?? 1;
        const occupied = workspaces.filter(workspace => workspace.occupied).map(workspace => workspace.id);
        return {
            activeId: activeId,
            occupied: occupied,
            ids: root._emptyStyle === "hide" ? root._pageByList(activeId, occupied) : root._pageByNumber(activeId)
        };
    }
    readonly property var _urgentIds: root._urgentHighlight ? Compositor.workspaces.filter(workspace => workspace.urgent).map(workspace => workspace.id) : []

    // Not bindings: _update sets them before _keys.
    property int _activeId: 1
    property int _activeKey: -1
    property var _shownIds: []
    property var _keys: []
    property var _keyIds: ({})
    property var _slots: ({})
    property int _nextKey: 0
    property int _activeIndex: -1
    property BarItem _activeSlot: null
    readonly property real _drift: root._driftOf(root._activeSlot, root._activeIndex)

    // The mark takes its room on the side it came from, so its target stays.
    property bool _cameDown: false

    on_ViewChanged: root._update()
    Component.onCompleted: root._update()

    // Every change goes through here in one order: the places first, so the
    // new active one is laid out before the mark is moved to it.
    function _update() {
        const view = root._view;
        const ids = view.ids;
        const keys = root._placeKeys(ids);
        const keyIds = {};
        for (const key in root._slots)
            keyIds[key] = root._keyIds[key];
        ids.forEach((id, index) => keyIds[keys[index]] = id);
        const previous = root._activeSlot;
        const drift = root._drift;
        const activeIndex = ids.indexOf(view.activeId);

        root._activeId = view.activeId;
        root._activeKey = keys[activeIndex] ?? -1;
        root._keyIds = keyIds;
        root._shownIds = ids;
        root._keys = keys;
        root._activeIndex = activeIndex;
        root._activeSlot = root._slots[keys[activeIndex]] ?? null;

        if (previous === null) {
            front.snap();
            back.snap();
            return;
        }
        const shift = drift - root._driftOf(root._activeSlot, root._activeIndex);
        front.launch(front.value + shift, front.velocity);
        back.launch(back.value + shift, back.velocity);
        if (root._activeSlot === null || root._activeSlot === previous)
            return;
        const down = root._roomStart(root._activeSlot) > root._roomStart(previous);
        // Turning, the ends swap, so the front always faces the new place.
        if (down !== root._cameDown) {
            const frontAt = front.value;
            const frontSpeed = front.velocity;
            front.launch(back.value, back.velocity);
            back.launch(frontAt, frontSpeed);
        }
        root._cameDown = down;
    }

    function _pageByNumber(activeId) {
        const first = root.shown > 0 ? Math.floor((activeId - 1) / root.shown) * root.shown : 0;
        // The active one stays in view beyond `total`.
        const last = root.total > 0 ? Math.min(first + root.shown, Math.max(root.total, activeId)) : first + root.shown;
        return Array.from({
            length: last - first
        }, (_, index) => first + index + 1);
    }

    function _pageByList(activeId, occupied) {
        const listed = occupied.filter(id => root.total === 0 || id <= root.total);
        if (!listed.includes(activeId))
            listed.push(activeId);
        listed.sort((first, second) => first - second);
        const first = root.shown > 0 ? Math.floor(listed.indexOf(activeId) / root.shown) * root.shown : 0;
        return listed.slice(first, first + root.shown);
    }

    // Reuses keys so dots stay put; the stack never reorders places.
    function _placeKeys(ids) {
        const order = dots.keys;
        const going = order.filter(key => !root._keys.includes(key));
        const keys = [];
        let gapStart = 0;
        let next = 0;
        let lastAt = -1;
        while (next < ids.length) {
            let end = next;
            while (end < ids.length && !root._shownIds.includes(ids[end]))
                end++;
            const keptAt = end < ids.length ? root._shownIds.indexOf(ids[end]) : root._shownIds.length;
            const limit = keptAt < root._keys.length ? order.indexOf(root._keys[keptAt]) : order.length;
            const freed = root._keys.slice(gapStart, keptAt);
            for (let index = next; index < end; index++) {
                const back = going.find(key => root._keyIds[key] === ids[index]);
                const backAt = back === undefined ? -1 : order.indexOf(back);
                let key = back;
                if (backAt <= lastAt || backAt >= limit) {
                    while (freed.length > 0 && order.indexOf(freed[0]) < lastAt)
                        freed.shift();
                    key = freed.length > 0 ? freed.shift() : root._nextKey++;
                }
                lastAt = Math.max(lastAt, order.indexOf(key));
                keys.push(key);
            }
            if (end < ids.length) {
                keys.push(root._keys[keptAt]);
                lastAt = order.indexOf(root._keys[keptAt]);
                gapStart = keptAt + 1;
            }
            next = end + 1;
        }
        return keys;
    }

    function _roomStart(slot) {
        return slot.offset + (1 - slot.presence) * root.dot / 2;
    }

    function _driftOf(slot, index) {
        return slot ? root._roomStart(slot) - index * root._step : 0;
    }

    // The room the mark takes beyond a dot, before the dot of `key`.
    // A swallowed dot waits in the middle, to come out alike to either side.
    function _extraBefore(key, swallowed) {
        if (swallowed)
            return Math.floor(root._extra / 2);
        if (key === root._activeKey)
            return root._cameDown ? root._extra : 0;
        // A going key is only in dots.keys, a new one only in _keys.
        const order = root._keys.includes(key) ? root._keys : dots.keys;
        return order.indexOf(key) > order.indexOf(root._activeKey) ? root._extra : 0;
    }

    function _passRoom(slot) {
        return (mark._start + mark._end) / 2 < root._roomStart(slot) + root.dot / 2 ? root._extra : 0;
    }

    // A rect in the bar's own axes: along it and across it.
    function _rect(along, across, alongSize, acrossSize) {
        return root._vertical ? Qt.rect(across, along, acrossSize, alongSize) : Qt.rect(along, across, alongSize, acrossSize);
    }

    readonly property bool _vertical: root.orientation === Qt.Vertical
    // Along the bar, what the dots and the mark's room open now.
    readonly property real _length: dots.length + root._extra * dots.presence
    readonly property real _settled: root._view.ids.length > 0 ? dots.settledLength + root._extra : 0
    // Where the open part starts along the item, so it stays in the middle
    // while the item's place grows or shrinks to it.
    readonly property real _lead: (root._settled - root._length) / 2
    readonly property real _across: root._vertical ? root.width : root.height

    present: root.shown > 0 && root._view.ids.length > 0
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
        model: root._keys
        // Holds the dot's room; the dot itself is drawn in the dot layer.
        delegate: BarItem {
            id: slot

            required property int modelData

            implicitWidth: root.dot
            implicitHeight: root.dot

            Component.onCompleted: {
                root._slots[slot.modelData] = slot;
                if (root._activeSlot === null && slot.modelData === root._keys[root._activeIndex])
                    root._activeSlot = slot;
            }
            Component.onDestruction: delete root._slots[slot.modelData]

            Morph {
                id: drawn

                parent: dotLayer

                readonly property int workspaceId: root._keyIds[slot.modelData] ?? 0
                readonly property bool active: drawn.workspaceId === root._activeId
                readonly property bool occupied: root._view.occupied.includes(drawn.workspaceId)
                readonly property bool urgent: root._urgentIds.includes(drawn.workspaceId)
                readonly property bool _going: !root._keys.includes(slot.modelData)
                property bool _goneInside: false
                readonly property bool _taken: drawn.active || drawn._leaving
                property bool _leaving: false
                readonly property real _top: slot.offset + extra.value
                readonly property real _inactiveStart: drawn._top + root._ring
                readonly property real _inactiveEnd: drawn._inactiveStart + root._inactive
                // From 0 to 1.
                readonly property real _covered: mark.visible ? Math.max(0, Math.min(1, (Math.min(drawn._inactiveEnd, mark._end) - Math.max(drawn._inactiveStart, mark._start)) / root._inactive)) : 0
                // By edges: _covered can miss 1 by rounding.
                readonly property bool _inside: mark.visible && mark._start <= drawn._inactiveStart && drawn._inactiveEnd <= mark._end
                readonly property bool _swallowed: drawn.active && drawn._inside
                readonly property real _share: drawn._goneInside ? 0 : slot.presenceScale * (drawn._taken ? 1 - drawn._covered * root._swallowDepth : 1)
                readonly property real _alongSize: root._inactive + (root.pill - root._inactive) * growth.value
                readonly property real _acrossSize: root._inactive + (root.dot - root._inactive) * growth.value
                // Grown, it starts where the mark's room does.
                readonly property real _along: drawn._inactiveStart - (extra.value + root._ring) * growth.value
                readonly property real _acrossAt: root._ring * (1 - growth.value)

                to: root._rect(drawn._along + drawn._alongSize * (1 - drawn._share) / 2, drawn._acrossAt + drawn._acrossSize * (1 - drawn._share) / 2, drawn._alongSize * drawn._share, drawn._acrossSize * drawn._share)
                spring: null
                color: {
                    if (drawn.urgent)
                        return Theme.critical.fill;
                    if (root._expand && drawn.active)
                        return Theme.content.active;
                    return root._emptyStyle === "dim" && !drawn.occupied ? Theme.content.quaternary : Theme.content.tertiary;
                }
                opacity: slot.presence

                on_GoingChanged: drawn._goneInside = drawn._going && drawn._inside
                onActiveChanged: drawn._leaving = !drawn.active && drawn._covered > 0

                // Mid-_update the mark is misplaced, so release on a frame.
                Connections {
                    target: FrameTicker
                    enabled: drawn._leaving

                    function onTicked() {
                        if (drawn._covered === 0)
                            drawn._leaving = false;
                    }
                }

                Animatable {
                    id: extra

                    to: !root._expand && !drawn.active ? root._passRoom(slot) : root._extraBefore(slot.modelData, drawn._swallowed)
                    spring: !root._expand && !drawn.active ? Motion.quick : Motion.smooth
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
                    onClicked: Compositor.focusWorkspace(drawn.workspaceId)
                }
            }
        }
    }

    // The mark's ends for "caterpillar".
    Animatable {
        id: front

        to: root._activeIndex * root._step + (root._cameDown ? root.pill : 0)
        spring: Motion.quick
    }

    Animatable {
        id: back

        to: root._activeIndex * root._step + (root._cameDown ? 0 : root.pill)
    }

    Item {
        id: dotLayer

        x: shape.x
        y: shape.y
    }

    Morph {
        id: shape

        to: root._rect(root._lead, Math.round((root._across - root.dot) / 2), 0, 0)
        spring: null

        Morph {
            id: mark

            z: 1
            visible: !root._expand && root._activeIndex >= 0
            // The front outruns the dots' growth; both ends stay in it.
            readonly property real _start: Math.min(Math.min(front.value, back.value) + root._drift, root._length - root.dot)
            readonly property real _end: Math.min(Math.max(front.value, back.value) + root._drift, root._length)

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
