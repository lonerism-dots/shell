pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

// The applications in the system tray, and what a click on one asks of it.
Singleton {
    id: root

    readonly property list<var> items: SystemTray.items.values

    function activate(item) {
        item.activate();
    }

    function secondaryActivate(item) {
        item.secondaryActivate();
    }

    function scroll(item, delta) {
        item.scroll(delta, false);
    }

    function openMenu(item, window, x, y) {
        item.display(window, x, y);
    }
}
