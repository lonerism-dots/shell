import QtQuick
import Quickshell

ShellRoot {
    id: root

    property QtObject _test: null

    Timer {
        interval: 1
        running: true

        onTriggered: {
            const path = Quickshell.env("LONERISM_QML_TEST_FILE").split("/").map(encodeURIComponent).join("/");
            const component = Qt.createComponent(Qt.resolvedUrl(path), Component.PreferSynchronous);
            if (component.status !== Component.Ready) {
                console.error(component.errorString());
                Qt.exit(1);
                return;
            }
            root._test = component.createObject(root);
            if (!root._test)
                Qt.exit(1);
        }
    }
}
