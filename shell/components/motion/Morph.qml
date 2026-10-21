import QtQuick

// Turns one rectangle into another: at progress 0 the item has the position,
// size and corner radius of `from`, at 1 those of `to`. Progress past 1 goes
// beyond `to`. `from` and `to` are in the parent's coordinates; `radius` is for
// whatever draws the shape.
Item {
    id: root

    required property real progress
    required property rect from
    required property rect to
    property real fromRadius: 0
    property real toRadius: 0

    readonly property real radius: root._mix(root.fromRadius, root.toRadius)

    function _mix(start, end) {
        return start + (end - start) * root.progress;
    }

    x: root._mix(root.from.x, root.to.x)
    y: root._mix(root.from.y, root.to.y)
    width: Math.max(0, root._mix(root.from.width, root.to.width))
    height: Math.max(0, root._mix(root.from.height, root.to.height))
}
