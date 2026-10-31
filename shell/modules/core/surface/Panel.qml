import QtQuick

Item {
    id: root

    // How far it reaches in from each edge: top, right, bottom, left.
    property vector4d insets: Qt.vector4d(0, 0, 0, 0)
    // From 0 to 1; given by the surface. Below 1 it moves out past its edges.
    property real shown: 1

    transform: Translate {
        x: (root.insets.y - root.insets.w) * (1 - root.shown)
        y: (root.insets.z - root.insets.x) * (1 - root.shown)
    }
}
