import QtQuick

Item {
    id: root

    required property real progress
    property real from: 0

    scale: root.from + (1 - root.from) * root.progress
}
