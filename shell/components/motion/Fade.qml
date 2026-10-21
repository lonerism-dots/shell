import QtQuick

// Fades the item in: at progress 0 its opacity is `from`, at 1 it is fully
// visible. Progress beyond 0..1 is ignored, because an item cannot be more than
// fully visible.
Item {
    id: root

    required property real progress
    property real from: 0

    opacity: root.from + (1 - root.from) * Math.max(0, Math.min(1, root.progress))
}
