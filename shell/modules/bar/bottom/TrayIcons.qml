pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import qs.components
import qs.components.motion.presets
import qs.modules.bar
import qs.services

// The tray's applications as icons in a column, each as wide as it is given,
// in their own colors or, with `[tray] monochrome`, in the color of the status
// icons. An icon comes and goes through Presence, out of and into the place of
// the one before it. A left click activates the application, or opens its menu
// when it has only a menu; a right click opens its menu, a middle click asks
// for its second action, the wheel scrolls it.
BarItem {
    id: root

    readonly property int size: root.available
    readonly property int gap: Appearance.spacing.inside
    readonly property bool monochrome: Config.values.tray?.monochrome ?? false

    // Every icon on screen in order, the going ones included.
    property list<Item> _icons: []

    function _top(index) {
        let top = 0;
        for (let other = 0; other < index; other++)
            top += root._icons[other].presence * (root.size + root.gap);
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

    implicitWidth: root._icons.length > 0 ? root.size : 0
    implicitHeight: {
        let most = 0;
        for (const icon of root._icons)
            most = Math.max(most, icon.presence);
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
            property bool _shown: !place.arriving
            readonly property real presence: shown.progress

            y: root._top(root._icons.indexOf(place))
            width: root.size
            height: root.size

            Component.onCompleted: {
                if (place.arriving)
                    Qt.callLater(() => place._shown = true);
            }

            Presence {
                id: shown

                anchors.fill: parent
                target: place._shown && !place.going ? 1 : 0
                from: Qt.point(0, -(root.size + root.gap))
                onProgressChanged: {
                    if (place.going && shown.progress <= 0)
                        root._remove(place);
                }

                Image {
                    id: picture

                    anchors.fill: parent
                    source: place.item.icon
                    sourceSize: Qt.size(root.size, root.size)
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
                // #TODO (popups): the application's menu as the shell's own popup;
                // Qt draws this one as a window of its own.
                const at = place.mapToItem(null, place.width, 0);
                Tray.openMenu(place.item, place.QsWindow.window, at.x, at.y);
            }
        }
    }
}
