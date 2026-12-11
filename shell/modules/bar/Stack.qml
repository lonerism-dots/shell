pragma ComponentBehavior: Bound

import QtQuick
import qs.components

Item {
    id: root

    property int orientation: Qt.Vertical
    property int spacing: Appearance.spacing.regular
    // Across the stack, the room each item is given.
    property int available: 0
    property string screenName: ""
    default property list<BarItem> items
    // Entries that come and go after `items`, each known by identity;
    // `delegate` makes a BarItem for each, given the entry as `modelData`.
    property list<var> model: []
    property Component delegate: null
    // What the stack is drawn in, such as a group. While it is not shown,
    // items come in at once; when its last items go, they stay for it to take
    // away, and leave once it is gone.
    property BarItem holder: null

    readonly property bool vertical: root.orientation === Qt.Vertical
    // How far its most open place is open, from 0 to 1.
    readonly property real presence: root._most()
    // Along the stack, as its places are open now.
    readonly property real length: Math.max(0, root._start(root._places.length, false) - root.spacing * root.presence)
    // Along the stack, once its places settle.
    readonly property real settledLength: Math.max(0, root._start(root._places.length, true) - root.spacing)
    // Of all places in order, going ones included.
    readonly property list<var> keys: root._places.map(place => place.key)

    // In order along the stack, going ones included.
    property list<Place> _places: []
    property bool _ready: false
    // Places made after the stack first fills come in from nothing. It fills
    // once it has room, so its items know their size from the start.
    property bool _started: false
    readonly property bool _holderHidden: root.holder !== null && root.holder.presence === 0

    function _most() {
        let most = 0;
        for (const place of root._places)
            most = Math.max(most, place.presence);
        return most;
    }

    function _start(index, settled) {
        let start = 0;
        for (let other = 0; other < index; other++) {
            const place = root._places[other];
            start += settled ? (place.present ? place.size + root.spacing : 0) : place.presence * (place.extent + root.spacing);
        }
        return start;
    }

    // In the middle of the room it has opened.
    function _at(place) {
        return root._start(root._places.indexOf(place), false) + (place.presence - 1) * place.extent / 2;
    }

    function _sync() {
        if (!root._ready || root.available <= 0)
            return;
        const wanted = [...root.items, ...(root.delegate ? root.model : [])];
        const places = [...root._places];
        let previous = -1;
        for (const key of wanted) {
            let at = places.findIndex(place => place.key === key);
            if (at < 0) {
                const owned = !root.items.includes(key);
                const item = owned ? root.delegate.createObject(root, {
                    modelData: key
                }) : key;
                at = previous + 1;
                places.splice(at, 0, placeComponent.createObject(root, {
                    key: key,
                    item: item,
                    owned: owned,
                    arriving: root._started && !root._holderHidden
                }));
            }
            previous = at;
        }
        root._places = places;
        // After the list is set, since a place that goes may leave at once.
        for (const place of places)
            place.going = !wanted.includes(place.key);
        root._hold();
        root._started = true;
    }

    // Holds the places still fully open once none means to show, and lets
    // them close once one does again.
    function _hold() {
        const keep = root.holder !== null && !root._places.some(place => place.present);
        for (const place of root._places)
            place.held = keep && (place.held || place.full);
    }

    function _remove(gone) {
        root._places = root._places.filter(place => place !== gone);
        gone.destroy();
    }

    implicitWidth: root.vertical ? root.available : root.settledLength
    implicitHeight: root.vertical ? root.settledLength : root.available

    onItemsChanged: root._sync()
    onModelChanged: root._sync()
    onDelegateChanged: root._sync()
    onAvailableChanged: {
        if (!root._started)
            root._sync();
    }

    Component.onCompleted: {
        root._ready = true;
        root._sync();
    }

    Connections {
        target: root.holder

        function onPresenceChanged() {
            if (root.holder.presence === 0) {
                for (const place of [...root._places])
                    place.release();
            }
        }
    }

    Component {
        id: placeComponent

        Place {
            id: place

            vertical: root.vertical
            available: root.available
            screenName: root.screenName
            at: root._at(place)
            onPresentChanged: root._hold()
            onGone: root._remove(place)
        }
    }
}
