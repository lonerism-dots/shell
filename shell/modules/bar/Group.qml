import QtQuick
import qs.components
import qs.services

BarItem {
    id: root

    default property alias items: zone.items
    property alias model: zone.model
    property alias delegate: zone.delegate

    readonly property int inset: Appearance.spacing.inside
    readonly property int padding: Appearance.spacing.between
    readonly property bool _empty: zone.implicitHeight === 0

    container: true
    implicitWidth: root._empty && zone.length === 0 ? 0 : root.available
    implicitHeight: root._empty ? 0 : zone.implicitHeight + 2 * root.padding

    // Gone, so what it took away with it leaves its zone.
    onPresenceChanged: {
        if (root.presence === 0)
            zone.release();
    }

    Box {
        width: root.width
        // Closes around what it holds, its padding too.
        height: zone.length + 2 * root.padding * zone.presence
        color: Theme.backdrop.hover
    }

    Zone {
        id: zone

        x: root.inset
        y: root.padding
        width: root.available - 2 * root.inset
        available: root.available - 2 * root.inset
        screenName: root.screenName
        bar: root.bar
        stacking: Zone.AroundCenter
        spacing: Appearance.spacing.inside
        keepsLast: true
    }
}
