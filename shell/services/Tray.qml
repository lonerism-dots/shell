pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

Singleton {
    id: root

    // #Hack(qmltypes): Quickshell describes UntypedObjectModel as opaque, so
    // `values` is unknown to qmllint; the disable goes once its qmltypes list it.
    readonly property list<var> items: SystemTray.items.values // qmllint disable missing-property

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
