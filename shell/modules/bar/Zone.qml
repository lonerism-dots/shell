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

    // None until the zone is given its bar.
    readonly property real _absentShare: root.bar?.absentShare ?? 0

    // How far its most present place is there, from 0 to 1.
    readonly property real presence: root._most()

    // Less the spacing after the last place, by how far a place is there.
    readonly property real length: Math.max(0, root._start(places.count, false) - root.spacing * root._most())

    function _most() {
        let most = 0;
        for (let index = 0; index < places.count; index++)
            most = Math.max(most, places.itemAt(index)?.presence ?? 0);
        return most;
    }

    function _start(index, settled) {
        let start = 0;
        for (let other = 0; other < index; other++) {
            const place = places.itemAt(other);
            if (place)
                start += (settled ? (place.present ? 1 : 0) : place.presence) * (place.extent + root.spacing);
        }
        return start;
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
            readonly property bool present: place.item.present
            property real extent: 0
            property real _width: 0
            // From 0 to 1; the places after it stand on it and move with it.
            readonly property real presence: Math.max(0, Math.min(1, opening.value))

            Animatable {
                id: opening

                to: place.present ? 1 : 0
                // A container opens a lag ahead of what it holds and closes a
                // lag behind, so what it holds stays inside it.
                spring: !place.item.container ? place.item.spring : place.present ? Motion.ahead(place.item.spring) : Motion.behind(place.item.spring)
            }

            // Only a whole size is kept, and only while the item means to show:
            // a going one may give up its width and its height one after the
            // other, or shrink on a spring of its own.
            function _keep() {
                if (place.present && place.item.implicitHeight > 0 && place.item.implicitWidth > 0) {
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

            y: root.stacking === Zone.FromBottom ? root.length - root._start(place.index, false) - place.extent - place._shift : root._start(place.index, false) + place._shift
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
