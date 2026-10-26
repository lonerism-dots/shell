pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import qs.components.motion
import qs.components
import qs.modules.bar
import qs.services

BarItem {
    id: root

    readonly property int size: root.available
    // The glyphs' live area at this size: Material Symbols draw within 20 of
    // their 24. The margin rounds half down, so a tie gives the larger icon.
    readonly property int _margin: Math.ceil(root.size * 2 / 24 - 0.5)
    readonly property int gap: Appearance.spacing.inside
    readonly property bool monochrome: Config.values.tray?.monochrome ?? false

    // Going icons included.
    property list<Item> _icons: []

    function _top(index) {
        let top = 0;
        for (let other = 0; other < index; other++)
            top += root._icons[other].room * (root.size + root.gap);
        return top;
    }

    function _sync() {
        const items = Tray.items;
        for (const icon of root._icons) {
            if (!items.includes(icon.item))
                icon.going = true;
        }
        for (const item of items) {
            if (!root._icons.some(icon => icon.item === item && !icon.going))
                root._icons = [...root._icons, icon.createObject(column, { item: item, arriving: root._ready })];
        }
    }

    function _remove(gone) {
        root._icons = root._icons.filter(other => other !== gone);
        gone.destroy();
    }

    property bool _ready: false

    present: root._icons.some(icon => !icon.going)
    implicitWidth: root._icons.length > 0 ? root.size : 0
    implicitHeight: {
        let most = 0;
        for (const icon of root._icons)
            most = Math.max(most, icon.room);
        return Math.max(0, root._top(root._icons.length) - root.gap * most);
    }

    Connections {
        target: Tray

        function onItemsChanged() {
            root._sync();
        }
    }

    Component.onCompleted: {
        root._sync();
        root._ready = true;
    }

    Item {
        id: column

        width: root.size
    }

    Component {
        id: icon

        Item {
            id: place

            required property var item
            required property bool arriving
            property bool going: false
            // From 0 to 1; the icons after it stand on it and move with it.
            readonly property real room: Math.max(0, Math.min(1, opening.value))

            Animatable {
                id: opening

                to: place.going ? 0 : 1
                onSettledChanged: {
                    if (opening.settled && place.going)
                        root._remove(place);
                }
            }

            Component.onCompleted: {
                if (place.arriving)
                    opening.launch(0, 0);
            }

            y: root._top(root._icons.indexOf(place)) + (place.room - 1) * root.size / 2
            width: root.size
            height: root.size
            scale: Math.max(root.bar.absentShare, place.room)
            opacity: Math.max(0, (place.room - root.bar.absentShare) / (1 - root.bar.absentShare))

            Item {
                x: root._margin
                y: root._margin
                width: root.size - 2 * root._margin
                height: width

                Image {
                    id: picture

                    anchors.fill: parent
                    source: place.item.icon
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
                enabled: !place.going
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.MiddleButton)
                        Tray.secondaryActivate(place.item);
                    else if (mouse.button === Qt.RightButton || place.item.onlyMenu)
                        place._openMenu();
                    else
                        Tray.activate(place.item);
                }
                onWheel: wheel => Tray.scroll(place.item, wheel.angleDelta.y)
            }

            function _openMenu() {
                if (!place.item.hasMenu)
                    return;
                // #TODO (popups): the application's menu as the shell's own
                // popup; Qt draws this one as a window of its own.
                const at = place.mapToItem(null, place.width, 0);
                Tray.openMenu(place.item, place.QsWindow.window, at.x, at.y);
            }
        }
    }
}
