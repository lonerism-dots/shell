import QtQuick
import qs.components
import qs.services

// A zone on a backdrop, as wide as the width it is given: its items get that
// width less a step on each side, and come and go from its center. The
// backdrop is as long as the items are now. With no item that takes place, it
// takes none.
BarItem {
    id: root

    default property alias items: zone.items

    // Between the backdrop's sides and the items.
    readonly property int inset: Appearance.spacing.inside
    // Between the backdrop's ends and the first and last items.
    readonly property int padding: Appearance.spacing.between
    readonly property bool _empty: zone.implicitHeight === 0

    implicitWidth: root._empty ? 0 : root.available
    implicitHeight: root._empty ? 0 : zone.implicitHeight + 2 * root.padding

    Box {
        width: root.width
        height: zone.length + 2 * root.padding
        color: Theme.backdrop.hover
    }

    Zone {
        id: zone

        x: root.inset
        y: root.padding
        width: root.available - 2 * root.inset
        available: root.available - 2 * root.inset
        screenName: root.screenName
        origin: "center"
        spacing: Appearance.spacing.inside
    }
}
