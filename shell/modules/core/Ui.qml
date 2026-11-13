import QtQuick
import qs.modules.bar
import qs.modules.core.surface
import qs.modules.core.surface.panel
import qs.modules.frame

Item {
    id: root

    required property Surface surface

    readonly property list<Panel> panels: [frame, bar]

    // --- PANELS ---

    Panel {
        id: frame

        surface: root.surface
        edge: Panel.All
        thickness: FrameTokens.width
    }

    Panel {
        id: bar

        surface: root.surface
        edge: Panel.Start
        thickness: BarTokens.enabled ? BarTokens.thickness : 0

        Bar {
            anchors.fill: parent
            screenName: root.surface.screenName
            startInset: bar.ends.x
            endInset: bar.ends.y
        }
    }

    // --- POPUPS ---

    // #TODO(popups): add the popups: notifications, the OSD, the command
    // palette, etc.
}
