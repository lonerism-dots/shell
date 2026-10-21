import QtQuick

// Moves the item into place: at progress 0 it is shifted by `from`, at 1 it is
// where its layout puts it. Progress past 1 carries it past that place, so a
// spring's overshoot is visible.
Item {
    id: root

    required property real progress
    property point from: Qt.point(0, 0)

    transform: Translate {
        x: root.from.x * (1 - root.progress)
        y: root.from.y * (1 - root.progress)
    }
}
