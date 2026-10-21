import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.modules.bar
import qs.modules.drawers.surface

// The whole screen, see-through, taking input only where the surface is.
PanelWindow {
    id: root

    required property string screenName
    required property int panelWidth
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
            x: root.panelWidth
            y: root.frame
            width: root.width - root.panelWidth - root.frame
            height: root.height - 2 * root.frame
        }
    }

    Surface {
        id: surface

        anchors.fill: parent
        edges: Qt.vector4d(root.frame, root.frame, root.frame, root.panelWidth)
    }

    Bar {
        width: root.panelWidth
        height: root.height
        frame: root.frame
        screenName: root.screenName
    }
}
