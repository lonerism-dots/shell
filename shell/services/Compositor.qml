pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Lonerism

// The compositor the session runs: its window options, workspaces, active
// window and keyboard layouts. A value is -1 while the compositor does not
// tell it. A session without a supported compositor is logged once.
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

    // Each one { id, name, monitor, active, focused, occupied, urgent }, by
    // id: `active` on its monitor, `focused` across all of them. The
    // compositor's special workspaces are left out.
    readonly property var workspaces: Hyprland.workspaces.values
        .filter(workspace => workspace.id > 0)
        .sort((first, second) => first.id - second.id)
        .map(workspace => ({
            id: workspace.id,
            name: workspace.name,
            monitor: workspace.monitor?.name ?? "",
            active: workspace.active,
            focused: workspace.focused,
            occupied: workspace.toplevels.values.length > 0,
            urgent: workspace.urgent
        }))
    // The title of the focused window, as Wayland reports it; empty without
    // one.
    readonly property string activeWindowTitle: ToplevelManager.activeToplevel?.title ?? ""
    // XKB codes, such as "us", and the one in use; empty while unknown.
    readonly property list<string> keyboardLayouts: backend.keyboardLayouts
    readonly property string keyboardLayout: backend.keyboardLayouts[backend.keyboardLayoutIndex] ?? ""

    function focusWorkspace(id) {
        Hyprland.dispatch(Hyprland.usingLua ? `hl.dsp.focus({ workspace = "${id}" })` : `workspace ${id}`);
    }

    function nextKeyboardLayout() {
        backend.nextKeyboardLayout();
    }

    readonly property string _hyprlandSignature: String(Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "")

    readonly property CompositorBackend _backend: CompositorBackend {
        id: backend

        hyprlandDirectory: root._hyprlandSignature ? `${Quickshell.env("XDG_RUNTIME_DIR")}/hypr/${root._hyprlandSignature}` : ""
    }

    Component.onCompleted: {
        if (!backend.name)
            // #TODO (logs): report as a notification, once there are any.
            console.warn("compositor: no supported compositor; window options are unknown");
    }
}
