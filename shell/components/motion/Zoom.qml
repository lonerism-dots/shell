import QtQuick

// Scales the item about its center: at progress 0 by `from`, at 1 to its own
// size. Progress past 1 goes beyond it.
Item {
    id: root

    required property real progress
    property real from: 0

    scale: root.from + (1 - root.from) * root.progress
}
