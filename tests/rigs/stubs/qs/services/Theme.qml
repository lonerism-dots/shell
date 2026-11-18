pragma Singleton

import QtQuick
import Rigs

QtObject {
    id: root

    readonly property list<string> _surfaceNames: ["dark", "light"]
    readonly property list<color> _surfaces: ["#202020", "#f0f0f0"]

    property color surface: root._surfaces[0]

    function reset() {
        root.surface = root._surfaces[0];
    }

    readonly property list<Control> controls: [
        Control {
            kind: Control.Choice
            name: "Surface"
            choices: root._surfaceNames
            value: root._surfaces.findIndex(surface => Qt.colorEqual(surface, root.surface))
            onActivated: index => root.surface = root._surfaces[index]
        }
    ]
}
