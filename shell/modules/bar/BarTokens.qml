pragma Singleton

import QtQuick
import qs.components

QtObject {
    id: root

    readonly property int thickness: Appearance.scaled(40)
    // A Qt.Edge.
    readonly property int edge: Qt.LeftEdge
    readonly property int orientation: root.edge === Qt.LeftEdge || root.edge === Qt.RightEdge ? Qt.Vertical : Qt.Horizontal
    // The size an item grows from and shrinks to, around its center.
    readonly property real absentShare: 0.4
}
