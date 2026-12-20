pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Lonerism as Plugin

// A value is -1 while the compositor does not tell it.
Singleton {
    id: root

    // Empty without a supported compositor.
    readonly property string name: compositor.name
    readonly property int windowRadius: compositor.windowRadius
    // 2 draws a quarter circle, more draws a squarer corner.
    readonly property real windowRoundingPower: compositor.windowRoundingPower
    readonly property int outerGapTop: compositor.outerGapTop
    readonly property int outerGapRight: compositor.outerGapRight
    readonly property int outerGapBottom: compositor.outerGapBottom
    readonly property int outerGapLeft: compositor.outerGapLeft
    readonly property int windowBorderSize: compositor.windowBorderSize

    // Each { id, name, monitor, active, focused, occupied, urgent }: `active`
    // on its monitor, `focused` across all; special workspaces left out.
    readonly property var workspaces: Hyprland.workspaces.values.filter(workspace => workspace.id > 0).sort((first, second) => first.id - second.id).map(workspace => ({
                id: workspace.id,
                name: workspace.name,
                monitor: workspace.monitor?.name ?? "",
                active: workspace.active,
                focused: workspace.focused,
                occupied: workspace.toplevels.values.length > 0,
                urgent: workspace.urgent
            }))
    // From Hyprland, which moves the focus in one event, where Wayland drops it
    // in between.
    readonly property bool hasActiveWindow: !root._noFocus && Hyprland.activeToplevel !== null
    readonly property string activeWindowTitle: root.hasActiveWindow ? (Hyprland.activeToplevel.title ?? "") : ""
    // XKB codes, such as "us", and the one in use; empty while unknown.
    readonly property list<string> keyboardLayouts: compositor.keyboardLayouts
    readonly property string keyboardLayout: compositor.keyboardLayouts[compositor.keyboardLayoutIndex] ?? ""

    // #Hack Quickshell keeps Hyprland.activeToplevel on an activewindowv2
    // event without an address; goes once Quickshell clears it.
    property bool _noFocus: false

    readonly property Connections _focus: Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "activewindowv2")
                root._noFocus = event.data === "";
            else if (event.name === "fullscreen")
                Hyprland.refreshToplevels();
            else if (event.name === "activespecial")
                Hyprland.refreshMonitors();
        }
    }

    // Fullscreen as Hyprland's fullscreen, not maximized.
    function hasFullscreen(screenName) {
        const monitor = Hyprland.monitors.values.find(monitor => monitor.name === screenName);
        const special = monitor?.lastIpcObject?.specialWorkspace?.name ?? "";
        const workspace = special ? Hyprland.workspaces.values.find(workspace => workspace.name === special) : monitor?.activeWorkspace;
        return workspace?.toplevels.values.some(window => window.lastIpcObject?.fullscreen > 1) ?? false;
    }

    function focusWorkspace(id) {
        Hyprland.dispatch(Hyprland.usingLua ? `hl.dsp.focus({ workspace = "${id}" })` : `workspace ${id}`);
    }

    function nextKeyboardLayout() {
        compositor.nextKeyboardLayout();
    }

    // Only under pixels more opaque than `ignoreAlpha`; kept across reloads of
    // the compositor's configuration.
    function setLayerBlur(layerNamespace, blur, ignoreAlpha) {
        compositor.setLayerBlur(layerNamespace, blur, ignoreAlpha);
    }

    readonly property string _hyprlandSignature: String(Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "")

    readonly property Plugin.Compositor _compositor: Plugin.Compositor {
        id: compositor

        hyprlandDirectory: root._hyprlandSignature ? `${Paths.runtime}/hypr/${root._hyprlandSignature}` : ""
    }

    Component.onCompleted: {
        if (!compositor.name)
            Reporter.report("other", "noCompositor");
    }
}
