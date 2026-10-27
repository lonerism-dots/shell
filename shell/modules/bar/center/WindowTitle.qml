import QtQuick
import qs.components
import qs.modules.bar
import qs.services

BarItem {
    id: root

    readonly property int maxLength: Appearance.scaled(320)
    readonly property Appearance.TextStyle style: Appearance.TextStyle {
        size: Appearance.type.size.regular
        weight: Appearance.type.weight.regular
        color: Theme.content.secondary
    }
    readonly property string text: Compositor.activeWindow ? Compositor.activeWindowTitle : [Os.user, Os.host].filter(part => part).join("@")

    // Whole pixels, so the turned line keeps them.
    implicitWidth: Math.ceil(label.implicitHeight)
    implicitHeight: Math.ceil(Math.min(label.implicitWidth, root.maxLength))

    Label {
        id: label

        width: root.implicitHeight
        style: root.style
        text: root.text
        elide: Text.ElideRight
        // A quarter turn back about the top left corner, then down by its
        // length: it runs up from the bottom left.
        transform: [
            Rotation {
                angle: -90
            },
            Translate {
                y: root.implicitHeight
            }
        ]
    }
}
