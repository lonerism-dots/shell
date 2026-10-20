pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.components.motion

// Lays its items out in a column, in the order they are written, each centered
// across it. An item rides on `motion` to its place when one before it changes
// height; an item with no height takes no place.
Item {
    id: root

    required property var motion
    property int spacing: Appearance.spacing.between
    default property list<Item> items

    readonly property var _starts: {
        const starts = [];
        let y = 0;
        for (const item of root.items) {
            starts.push(y);
            if (item.implicitHeight > 0)
                y += item.implicitHeight + root.spacing;
        }
        starts.push(Math.max(0, y - root.spacing));
        return starts;
    }

    implicitWidth: Math.max(0, ...Array.from(root.items, item => item.implicitWidth))
    implicitHeight: root._starts[root.items.length]

    Repeater {
        model: root.items.length

        delegate: Item {
            id: place

            required property int index

            readonly property Item item: root.items[place.index]

            y: slide.value
            width: root.width
            height: place.item.implicitHeight

            Binding {
                target: place.item
                property: "parent"
                value: place
            }

            Binding {
                target: place.item
                property: "x"
                value: Math.round((place.width - place.item.implicitWidth) / 2)
            }

            Spring {
                id: slide

                spec: root.motion
                target: root._starts[place.index]
            }

            Component.onCompleted: slide.jump()
        }
    }
}
