import QtQuick
import qs.modules.core.surface
import qs.modules.bar.start
import qs.modules.bar.center
import qs.modules.bar.end
import qs.services

Panel {
    id: root

    required property Surface surface
    required property string screenName

    readonly property bool _vertical: SurfaceTokens.axis === Qt.Vertical
    readonly property int _thickness: BarTokens.enabled ? BarTokens.thickness : 0

    insets: Qt.vector4d(SurfaceTokens.side === Qt.TopEdge ? root._thickness : 0, SurfaceTokens.side === Qt.RightEdge ? root._thickness : 0, SurfaceTokens.side === Qt.BottomEdge ? root._thickness : 0, SurfaceTokens.side === Qt.LeftEdge ? root._thickness : 0)
    visible: BarTokens.enabled

    Zone {
        anchors.fill: parent
        orientation: SurfaceTokens.axis
        screenName: root.screenName
        startInset: root._vertical ? root.surface.insets.x : root.surface.insets.w
        endInset: root._vertical ? root.surface.insets.z : root.surface.insets.y
        start: [
            Logo {},
            Group {
                Workspaces {}
            }
        ]
        center: [
            WindowTitle {}
        ]
        end: [
            Clock {},
            Group {
                model: Tray.items
                delegate: TrayIcon {}
            },
            Group {
                NetworkStatus {}
                BluetoothStatus {}
                PowerStatus {}
            }
        ]
    }
}
