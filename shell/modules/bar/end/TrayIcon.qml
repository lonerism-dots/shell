import QtQuick
import QtQuick.Effects
import Quickshell
import qs.modules.bar
import qs.services

BarItem {
    id: root

    // A tray item.
    required property var modelData

    readonly property int size: root.available
    // The glyphs' live area at this size: Material Symbols draw within 20 of
    // their 24. The margin rounds half down, so a tie gives the larger icon.
    readonly property int _margin: Math.ceil(root.size * 2 / 24 - 0.5)

    // #TODO(monochrome) Create something like a single monochrome setting in
    // the config file, so that the entire interface, including icons, becomes
    // monochrome. But this setting can be left as is. Actually, it would be
    // possible to create several personalized spaces. Several scales with
    // different thresholds.
    readonly property bool monochrome: Config.value("bar.trayMonochrome") ?? false

    // The tray may destroy the item before its place has left the bar.
    property string _icon: ""

    Binding on _icon {
        when: root.modelData !== null
        value: root.modelData?.icon ?? ""
        restoreMode: Binding.RestoreNone
    }

    implicitWidth: root.size
    implicitHeight: root.size

    Item {
        x: root._margin
        y: root._margin
        width: root.size - 2 * root._margin
        height: width

        Image {
            id: picture

            anchors.fill: parent
            source: root._icon
            sourceSize: Qt.size(parent.width, parent.height)
            visible: !root.monochrome
        }

        Rectangle {
            id: fill

            anchors.fill: parent
            color: Theme.content.secondary
            visible: false
        }

        MultiEffect {
            anchors.fill: parent
            visible: root.monochrome
            source: fill
            maskEnabled: true
            maskSource: picture
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton)
                Tray.secondaryActivate(root.modelData);
            else if (mouse.button === Qt.RightButton || root.modelData.onlyMenu)
                root._openMenu();
            else
                Tray.activate(root.modelData);
        }
        onWheel: wheel => Tray.scroll(root.modelData, wheel.angleDelta.y)
    }

    function _openMenu() {
        if (!root.modelData.hasMenu)
            return;
        // #TODO(popups) the application's menu as the shell's own
        // popup; Qt draws this one as a window of its own.
        const at = root.mapToItem(null, root.width, 0);
        Tray.openMenu(root.modelData, root.QsWindow.window, at.x, at.y);
    }
}
