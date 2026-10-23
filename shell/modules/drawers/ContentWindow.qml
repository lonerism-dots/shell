import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.modules.bar
import qs.modules.drawers.surface
import qs.services

// The whole screen, see-through, taking input only where the surface is, and
// none under a fullscreen window, which keeps every click.
PanelWindow {
    id: root

    required property string screenName
    required property int panelWidth
    required property int frame

    readonly property string layerNamespace: "lonerism-drawers"
    // Below the surface's alpha, so the compositor blurs under the pixels the
    // surface covers whole and not under those along its smoothed edges,
    // which it covers only in part.
    readonly property real blurMargin: 0.03
    readonly property bool _blur: Config.values.surface?.blur ?? true
    readonly property real _blurAlpha: Math.max(0, surface.color.a - root.blurMargin)

    on_BlurChanged: root._setBlur()
    on_BlurAlphaChanged: root._setBlur()
    Component.onCompleted: root._setBlur()

    function _setBlur() {
        Compositor.setLayerBlur(root.layerNamespace, root._blur, root._blurAlpha);
    }

    WlrLayershell.namespace: root.layerNamespace
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: "transparent"
    mask: Compositor.hasFullscreen(root.screenName) ? noInput : onSurface

    Region {
        id: noInput
    }

    Region {
        id: onSurface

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
