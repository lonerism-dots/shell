import QtQuick
import qs.components
import qs.modules.bar
import qs.services

BarItem {
    id: root

    readonly property int maxLength: Appearance.scaled(320)
    readonly property Appearance.TextStyle textStyle: Appearance.TextStyle {
        size: Appearance.type.size.regular
        weight: Appearance.type.weight.regular
        color: Theme.content.secondary
    }
    readonly property string text: Compositor.hasActiveWindow ? Compositor.activeWindowTitle : [SysInfo.user, SysInfo.host].filter(part => part).join("@")

    readonly property bool _vertical: root.orientation === Qt.Vertical
    // Whole pixels, so a turned line keeps them.
    readonly property int _length: Math.ceil(Math.min(label.implicitWidth, root.maxLength))
    readonly property int _thickness: Math.ceil(label.implicitHeight)

    implicitWidth: root._vertical ? root._thickness : root._length
    implicitHeight: root._vertical ? root._length : root._thickness

    Label {
        id: label

        width: root._length
        textStyle: root.textStyle
        text: root.text
        elide: Text.ElideRight
        // In a vertical bar, a quarter turn back about the top left corner,
        // then down by its length: it runs up from the bottom left.
        transform: [
            Rotation {
                angle: root._vertical ? -90 : 0
            },
            Translate {
                y: root._vertical ? root._length : 0
            }
        ]
    }
}
