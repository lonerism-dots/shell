import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.modules.drawers.surface

// The whole screen, see-through, taking input only where the surface is.
PanelWindow {
    id: root

    required property int stripHeight

    WlrLayershell.namespace: "lonerism-drawers"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: "transparent"
    mask: Region {
        width: root.width
        height: root.stripHeight
    }

    Surface {
        anchors.fill: parent
        stripHeight: root.stripHeight
    }
}
