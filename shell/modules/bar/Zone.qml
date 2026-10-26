pragma ComponentBehavior: Bound

import QtQuick
import qs.components.motion
import qs.components

Item {
    id: root

    property int available: 0
    property string screenName: ""
    property Bar bar: null
    enum Stacking {
        FromTop,
        FromBottom,
        AroundCenter
    }

    property int stacking: Zone.FromTop
    property int spacing: Appearance.spacing.between
    default property list<BarItem> items
    // Entries that come and go after `items`, each known by identity;
    // `delegate` makes a BarItem for each, given the entry as `modelData`.
    property list<var> model: []
    property Component delegate: null

    // None until the zone is given its bar.
    readonly property real _absentShare: root.bar?.absentShare ?? 0

    // Going places included, in stacking order.
    property list<Item> _places: []
    property bool _ready: false
    // Places made after the zone is first filled come in from nothing.
    property bool _started: false

    // How far its most present place is there, from 0 to 1.
    readonly property real presence: root._most()

    // Less the spacing after the last place, by how far a place is there.
    readonly property real length: Math.max(0, root._start(root._places.length, false) - root.spacing * root._most())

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

    function _sync() {
        if (!root._ready)
            return;
        const wanted = [...root.items, ...(root.delegate ? root.model : [])];
        const places = [...root._places];
        let previous = -1;
        for (const key of wanted) {
            let at = places.findIndex(place => place.key === key);
            if (at < 0) {
                const owned = !root.items.includes(key);
                const item = owned ? root.delegate.createObject(root, { modelData: key }) : key;
                at = previous + 1;
                places.splice(at, 0, placeComponent.createObject(root, { key: key, item: item, owned: owned, arriving: root._started }));
            }
            previous = at;
        }
        root._places = places;
        // After the list is set, since a place that goes may leave at once.
        for (const place of places)
            place.going = !wanted.includes(place.key);
    }

    function _remove(gone) {
        root._places = root._places.filter(place => place !== gone);
        gone.destroy();
    }

    onItemsChanged: root._sync()
    onModelChanged: root._sync()
    onDelegateChanged: root._sync()
    Component.onCompleted: {
        root._ready = true;
        root._sync();
        root._started = true;
    }

    implicitWidth: root.available
    implicitHeight: Math.max(0, root._start(root._places.length, true) - root.spacing)

    Component {
        id: placeComponent

        Item {
            id: place

            required property var key
            required property BarItem item
            // Made by the delegate, so destroyed with its place.
            required property bool owned
            required property bool arriving
            property bool going: false

            readonly property bool present: !place.going && place.item.present
            // The item's whole size, kept while it means to show.
            property real size: 0
            readonly property real extent: resize.value
            property real _width: 0
            // From 0 to 1; the places after it stand on it and move with it.
            readonly property real presence: Math.max(0, Math.min(1, opening.value))

            Animatable {
                id: opening

                to: place.present ? 1 : 0
                // A container opens a lag ahead of what it holds and closes a
                // lag behind, so what it holds stays inside it.
                spring: !place.item.container ? place.item.spring : place.present ? Motion.ahead(place.item.spring) : Motion.behind(place.item.spring)
                onSettledChanged: place._leave()
            }

            // It moves the places after it, so it does not overshoot.
            Animatable {
                id: resize

                to: place.size
                spring: Motion.smooth
            }

            onGoingChanged: place._leave()

            function _leave() {
                if (place.going && opening.settled && opening.value === 0)
                    root._remove(place);
            }

            // A closed place takes a new size at once; an open one grows to it.
            function _keep() {
                if (place.present && place.item.implicitHeight > 0 && place.item.implicitWidth > 0) {
                    place.size = place.item.implicitHeight;
                    place._width = place.item.implicitWidth;
                    if (place.presence === 0)
                        resize.snap();
                }
            }

            Connections {
                target: place.item

                function onImplicitHeightChanged() {
                    place._keep();
                }

                function onImplicitWidthChanged() {
                    place._keep();
                }
            }

            // After the place, so its bindings never read a destroyed item.
            Component.onDestruction: {
                if (place.owned)
                    place.item.destroy();
            }
            Component.onCompleted: {
                if (place.arriving)
                    opening.launch(0, 0);
                place._keep();
            }

            readonly property real _shift: (place.presence - 1) * place.extent / 2
            readonly property real _start: root._start(root._places.indexOf(place), false)

            y: root.stacking === Zone.FromBottom ? root.length - place._start - place.extent - place._shift : place._start + place._shift
            width: root.width
            height: place.extent

            // Blur draws the content without its own scale and opacity, so they
            // are set around both.
            Item {
                anchors.fill: parent
                // Unclamped, so a bouncing spring overshoots the item's size
                // but not the room the others stand on.
                scale: place.item.container ? 1 : root._absentShare + (1 - root._absentShare) * opening.value
                opacity: place.item.container ? 1 : place.presence

                Item {
                    id: content

                    anchors.fill: parent
                }

                Blur {
                    source: content
                    mask: content
                    shown: !place.present && !place.item.container
                    spring: Motion.quick
                    strength: Motion.Subtle
                }
            }

            Binding {
                target: place.item
                property: "parent"
                value: content
            }

            Binding {
                target: place.item
                property: "enabled"
                value: place.present
            }

            Binding {
                target: place.item
                property: "x"
                value: Math.round((place.width - place._width) / 2)
            }

            Binding {
                target: place.item
                property: "available"
                value: root.available
            }

            Binding {
                target: place.item
                property: "screenName"
                value: root.screenName
            }

            Binding {
                target: place.item
                property: "bar"
                value: root.bar
            }
        }
    }
}
