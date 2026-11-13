pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.modules.core.surface
import qs.modules.core.surface.panel
import qs.services

Variants {
    model: Quickshell.screens

    Scope {
        id: scope

        required property ShellScreen modelData

        Variants {
            model: [Qt.TopEdge, Qt.RightEdge, Qt.BottomEdge, Qt.LeftEdge]

            Exclusion {
                required property int modelData

                screen: scope.modelData
                edge: modelData
                size: surface.inset(modelData)
            }
        }

        // #Hack(qmltypes): Quickshell describes PanelWindow as not creatable; the
        // disable goes once its qmltypes allow it.
        PanelWindow { // qmllint disable uncreatable-type
            id: window

            readonly property string layerNamespace: "lonerism"
            // Below the surface's alpha, so the compositor does not blur under its
            // antialiased edge.
            readonly property real blurMargin: 0.03
            readonly property bool _blur: Config.value("surface.blur") ?? true
            readonly property real _blurAlpha: Math.max(0, surface.color.a - window.blurMargin)

            on_BlurChanged: window._setBlur()
            on_BlurAlphaChanged: window._setBlur()
            Component.onCompleted: window._setBlur()

            function _setBlur() {
                Compositor.setLayerBlur(window.layerNamespace, window._blur, window._blurAlpha);
            }

            screen: scope.modelData
            WlrLayershell.namespace: window.layerNamespace
            // Above a fullscreen window while the panels leave it; a surface left
            // on Overlay would stop the compositor's direct scanout.
            WlrLayershell.layer: surface.controller.fullscreen && surface.shown > 0 ? WlrLayer.Overlay : WlrLayer.Top
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            color: "transparent"
            mask: surface.controller.fullscreen ? noInput : onSurface

            Region {
                id: noInput
            }

            Region {
                id: onSurface

                item: surface

                Region {
                    intersection: Intersection.Subtract
                    x: surface.opening.x
                    y: surface.opening.y
                    width: surface.opening.width
                    height: surface.opening.height
                }
            }

            Surface {
                id: surface

                anchors.fill: parent
                screenName: scope.modelData.name
            }
        }
    }
}
