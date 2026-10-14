import QtQuick
import Quickshell
import Quickshell.Wayland

// Reserves `size` along one edge of its screen and draws nothing.
PanelWindow {
    id: root

    // "top", "right", "bottom" or "left".
    required property string edge
    required property int size

    WlrLayershell.namespace: "lonerism-exclusion"
    anchors.top: root.edge === "top"
    anchors.right: root.edge === "right"
    anchors.bottom: root.edge === "bottom"
    anchors.left: root.edge === "left"
    exclusiveZone: root.size
    implicitWidth: 1
    implicitHeight: 1
    color: "transparent"
    mask: Region {}
}
