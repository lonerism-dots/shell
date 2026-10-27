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
    }

    Bar {
        id: bar

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        surface: root.surface
        screenName: root.surface.screenName
    }
}
