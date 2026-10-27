import QtQuick
import qs.components
import qs.services

BarItem {
    id: root

    default property alias items: stack.items
    property alias model: stack.model
    property alias delegate: stack.delegate

    readonly property int inset: Appearance.spacing.inside
    readonly property int padding: Appearance.spacing.between

    readonly property bool _vertical: root.orientation === Qt.Vertical
    readonly property bool _empty: stack.settledLength === 0
    readonly property real _settled: root._empty ? 0 : stack.settledLength + 2 * root.padding
    // Along the group, its stack as open now and the padding around it.
    readonly property real _length: stack.length + 2 * root.padding * stack.presence
    readonly property real _alongSize: root._vertical ? root.height : root.width

    implicitWidth: root._vertical ? (root._empty ? 0 : root.available) : root._settled
    implicitHeight: root._vertical ? root._settled : (root._empty ? 0 : root.available)

    // Around the group's middle along it, which its place keeps centered.
    Box {
        readonly property real along: (root._alongSize - root._length) / 2

        x: root._vertical ? 0 : along
        y: root._vertical ? along : 0
        width: root._vertical ? root.width : root._length
        height: root._vertical ? root._length : root.height
        color: Theme.backdrop.hover
    }

    Stack {
        id: stack

        readonly property real along: (root._alongSize - stack.length) / 2

        x: root._vertical ? root.inset : stack.along
        y: root._vertical ? stack.along : root.inset
        orientation: root.orientation
        spacing: Appearance.spacing.inside
        available: root.available - 2 * root.inset
        screenName: root.screenName
        holder: root
    }
}
