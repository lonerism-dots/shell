pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.components.motion
import qs.components.motion.presets
import qs.modules.bar
import qs.services

// The focused window's title, or user@host without a focused window, read from
// the bottom up and cut short at maxLength. Another window comes in through
// Change, while a window's own new title changes in place. Its place takes the
// new length at once, and the line follows on a spring, centered in it.
BarItem {
    id: root

    readonly property int maxLength: Appearance.scaled(320)
    readonly property Appearance.TextStyle style: Appearance.TextStyle {
        size: Appearance.type.size.regular
        weight: Appearance.type.weight.regular
        color: Theme.content.secondary
    }
    readonly property string text: Compositor.activeWindow ? Compositor.activeWindowTitle : [Os.user, Os.host].filter(part => part).join("@")

    implicitWidth: change.height
    implicitHeight: change.width

    Spring {
        id: length

        spec: Physics.defaultSpatial
        target: change.width
    }

    Component.onCompleted: length.jump()

    Change {
        id: change

        width: implicitWidth
        height: implicitHeight
        key: Compositor.activeWindow
        value: root.text
        alignment: Qt.AlignLeft
        // A quarter turn back about the top left corner, then down to where
        // the line now starts: it runs up from the bottom left.
        transform: [
            Rotation {
                angle: -90
            },
            Translate {
                y: (root.height + length.value) / 2
            }
        ]

        delegate: Item {
            id: line

            required property var value

            // Whole pixels, so the turned line keeps them.
            implicitWidth: Math.ceil(Math.min(label.implicitWidth, root.maxLength))
            implicitHeight: Math.ceil(label.implicitHeight)

            Label {
                id: label

                width: line.implicitWidth
                style: root.style
                text: line.value
                elide: Text.ElideRight
            }
        }
    }
}
