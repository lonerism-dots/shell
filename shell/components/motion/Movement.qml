import QtQuick

Item {
    id: root

    required property real progress
    property point from: Qt.point(0, 0)

    transform: Translate {
        x: root.from.x * (1 - root.progress)
        y: root.from.y * (1 - root.progress)
    }
}
