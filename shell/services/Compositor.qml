pragma Singleton

import QtQuick
import Quickshell
import Lonerism

// The compositor the session runs and its window options; a value is -1 while
// the compositor does not tell it. A session without a supported compositor
// is logged once.
Singleton {
    id: root

    // Such as "Hyprland"; empty without a supported compositor.
    readonly property string name: backend.name
    readonly property int windowRadius: backend.windowRadius
    // 2 draws a quarter circle, more draws a squarer corner.
    readonly property real windowRoundingPower: backend.windowRoundingPower
    readonly property int outerGapTop: backend.outerGapTop
    readonly property int outerGapRight: backend.outerGapRight
    readonly property int outerGapBottom: backend.outerGapBottom
    readonly property int outerGapLeft: backend.outerGapLeft
    readonly property int windowBorderSize: backend.windowBorderSize

    readonly property string _hyprlandSignature: String(Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "")

    readonly property CompositorBackend _backend: CompositorBackend {
        id: backend

        hyprlandDirectory: root._hyprlandSignature ? `${Quickshell.env("XDG_RUNTIME_DIR")}/hypr/${root._hyprlandSignature}` : ""
    }

    Component.onCompleted: {
        if (!backend.name)
            console.warn("compositor: no supported compositor; window options are unknown");
    }
}
