import QtQuick
import qs.modules.bar
import qs.modules.core.surface
import qs.modules.core.surface.panel
import qs.modules.frame

Item {
    id: root

    required property Surface surface

    readonly property list<Panel> panels: [frame, bar]

    // #TODO(popups): add the popups: notifications, the OSD, the command
    // palette, etc.

    Frame {
        id: frame

        shown: root.surface.shown
    }

    Bar {
        id: bar

        shown: root.surface.shown
        x: CoreTokens.side === Qt.RightEdge ? root.width - BarTokens.thickness : 0
        y: CoreTokens.side === Qt.BottomEdge ? root.height - BarTokens.thickness : 0
        width: CoreTokens.axis === Qt.Vertical ? BarTokens.thickness : root.width
        height: CoreTokens.axis === Qt.Vertical ? root.height : BarTokens.thickness
        surface: root.surface
        screenName: root.surface.screenName
    }
}
