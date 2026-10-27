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

    readonly property bool _vertical: BarTokens.orientation === Qt.Vertical

    insets: Qt.vector4d(BarTokens.edge === Qt.TopEdge ? BarTokens.thickness : 0, BarTokens.edge === Qt.RightEdge ? BarTokens.thickness : 0, BarTokens.edge === Qt.BottomEdge ? BarTokens.thickness : 0, BarTokens.edge === Qt.LeftEdge ? BarTokens.thickness : 0)
    implicitWidth: root._vertical ? BarTokens.thickness : 0
    implicitHeight: root._vertical ? 0 : BarTokens.thickness

    Zone {
        anchors.fill: parent
        orientation: BarTokens.orientation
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
