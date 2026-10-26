import QtQuick

Item {
    id: root

    required property real progress
    property real from: 0

    opacity: root.from + (1 - root.from) * Math.max(0, Math.min(1, root.progress))
}
