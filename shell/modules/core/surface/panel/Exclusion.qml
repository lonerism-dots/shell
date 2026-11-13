import QtQuick
import Quickshell
import Quickshell.Wayland

// #Hack(qmltypes): Quickshell describes PanelWindow as not creatable; the
// disable goes once its qmltypes allow it.
PanelWindow { // qmllint disable uncreatable-type
    id: root

    // A Qt.Edge.
    required property int edge
    required property int size

    WlrLayershell.namespace: "lonerism-exclusion"
    anchors.top: root.edge === Qt.TopEdge
    anchors.right: root.edge === Qt.RightEdge
    anchors.bottom: root.edge === Qt.BottomEdge
    anchors.left: root.edge === Qt.LeftEdge
    exclusiveZone: root.size
    implicitWidth: 1
    implicitHeight: 1
    color: "transparent"
    mask: Region {}
}
