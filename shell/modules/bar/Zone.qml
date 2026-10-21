pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.components.motion.presets

// Lays its items out in a column from `origin`, in the order they are written:
// "top" from its top edge down, "bottom" from its bottom edge up, "center" top
// down, for whatever centers the zone. Each item is centered across it and
// gets the same `available` and `screenName`. An item with no height takes no
// place: it comes and goes through Presence, out of the place a step toward
// the origin, one after another outward from the origin. A going item keeps
// drawing until it is gone. `implicitHeight` is the length with every item in
// its place, `length` the length now.
Item {
    id: root

    property int available: 0
    property string screenName: ""
    // "top", "bottom" or "center".
    property string origin: "top"
    property int spacing: Appearance.spacing.between
    default property list<BarItem> items

    // Less the spacing after the last place, as far as any place is there.
    readonly property real length: Math.max(0, root._start(places.count, false) - root.spacing * root._most())

    function _most() {
        let most = 0;
        for (let index = 0; index < places.count; index++)
            most = Math.max(most, places.itemAt(index)?.presence ?? 0);
        return most;
    }

    // Where place `index` starts, counted from the origin's end for "bottom":
    // each place before it as long as it is now and as far as it is there, or,
    // with `settled`, as it will stand.
    function _start(index, settled) {
        let start = 0;
        for (let other = 0; other < index; other++) {
            const place = places.itemAt(other);
            if (place)
                start += (settled ? (place.present ? 1 : 0) : place.presence) * (place.extent + root.spacing);
        }
        return start;
    }

    // -1 for a place that settles above the center of a "center" zone, 1 below
    // it, 0 on it; -1 for "bottom", 1 for "top": the way from the origin to it.
    function _side(index) {
        if (root.origin === "top")
            return 1;
        if (root.origin === "bottom")
            return -1;
        const place = places.itemAt(index);
        const extent = place?.extent ?? 0;
        const middle = root._start(index, true) + extent / 2;
        const length = place?.present ? root.implicitHeight : root.implicitHeight + extent + (root.implicitHeight > 0 ? root.spacing : 0);
        return middle < length / 2 - 0.5 ? -1 : middle > length / 2 + 0.5 ? 1 : 0;
    }

    // The nearest place from `index` along `step` that `wanted` picks, or null.
    function _nearest(index, step, wanted) {
        for (let other = index + step; other >= 0 && other < places.count; other += step) {
            const place = places.itemAt(other);
            if (place && wanted(place))
                return place;
        }
        return null;
    }

    // A coming place follows the nearest one toward the origin that is there or
    // coming; a going one follows the nearest one away from it that is going.
    // A place already there or already gone follows none.
    function _target(index) {
        const place = places.itemAt(index);
        if (!place)
            return 0;
        // Written order runs from the origin, except above a center.
        const side = root._side(index);
        const outward = root.origin === "center" ? side : 1;
        if (place.present) {
            if (outward === 0 || place.presence >= 1)
                return 1;
            // Only one on its own side of a center: the two nearest an even
            // center would wait on each other.
            const inner = root._nearest(index, -outward, other => other.present && (root.origin !== "center" || root._side(other.index) === side));
            return inner?.presence ?? 1;
        }
        if (place.presence <= 0)
            return 0;
        const outer = outward === 0
            ? [root._nearest(index, -1, other => !other.present), root._nearest(index, 1, other => !other.present)]
            : [root._nearest(index, outward, other => !other.present)];
        return Math.max(0, ...outer.map(other => other?.presence ?? 0));
    }

    implicitWidth: root.available
    implicitHeight: Math.max(0, root._start(places.count, true) - root.spacing)

    Repeater {
        id: places

        model: root.items.length

        delegate: Item {
            id: place

            required property int index

            readonly property BarItem item: root.items[place.index]
            readonly property bool present: place.item.implicitHeight > 0
            property real extent: 0
            property real _width: 0
            readonly property real presence: shown.progress

            // Only a whole size is kept: an item that goes may give up its width
            // and its height one after the other.
            function _keep() {
                if (place.item.implicitHeight > 0 && place.item.implicitWidth > 0) {
                    place.extent = place.item.implicitHeight;
                    place._width = place.item.implicitWidth;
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

            Component.onCompleted: place._keep()

            readonly property real _shift: (place.presence - 1) * place.extent / 2

            y: root.origin === "bottom" ? root.length - root._start(place.index, false) - place.extent - place._shift : root._start(place.index, false) + place._shift
            width: root.width
            height: place.extent

            Presence {
                id: shown

                anchors.fill: parent
                target: root._target(place.index)
                from: Qt.point(0, -root._side(place.index) * (place.extent + root.spacing))
            }

            Binding {
                target: place.item
                property: "parent"
                value: shown.contentItem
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
        }
    }
}
