import QtQuick
import qs.modules.bar
import qs.modules.frame

Item {
    id: root

    required property Surface surface

    readonly property list<Panel> panels: [frame, bar]

    // #TODO (popups): add the popups: notifications, the OSD, the command
    // palette, etc.

    Frame {
        id: frame

        shown: root.surface.shown
    }

    Bar {
        id: bar

        shown: root.surface.shown
        x: SurfaceTokens.side === Qt.RightEdge ? root.width - BarTokens.thickness : 0
        y: SurfaceTokens.side === Qt.BottomEdge ? root.height - BarTokens.thickness : 0
        width: SurfaceTokens.axis === Qt.Vertical ? BarTokens.thickness : root.width
        height: SurfaceTokens.axis === Qt.Vertical ? root.height : BarTokens.thickness
        surface: root.surface
        screenName: root.surface.screenName
    }
}
