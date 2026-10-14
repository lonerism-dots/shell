import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.modules.drawers.surface

// The whole screen, see-through, taking input only where the surface is.
PanelWindow {
    id: root

    required property int stripHeight
    required property int frame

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
        item: surface

        Region {
            intersection: Intersection.Subtract
            x: root.frame
            y: root.stripHeight
            width: root.width - 2 * root.frame
            height: root.height - root.stripHeight - root.frame
        }
    }

    Surface {
        id: surface

        anchors.fill: parent
        stripHeight: root.stripHeight
        frame: root.frame
    }
}
