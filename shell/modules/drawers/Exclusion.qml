import QtQuick
import Quickshell
import Quickshell.Wayland

// Reserves the strip at the top of its screen and draws nothing.
PanelWindow {
    required property int stripHeight

    WlrLayershell.namespace: "lonerism-exclusion"
    anchors.top: true
    exclusiveZone: stripHeight
    implicitWidth: 1
    implicitHeight: 1
    color: "transparent"
    mask: Region {}
}
