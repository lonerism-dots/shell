pragma Singleton

import QtQuick
import Rigs

QtObject {
    id: root

    readonly property string _startScheme: "dark"
    readonly property list<string> _schemes: ["dark", "light"]

    property string scheme: root._startScheme

    function reset() {
        root.scheme = root._startScheme;
    }

    readonly property list<Control> controls: [
        Control {
            kind: Control.Choice
            name: "Scheme"
            choices: root._schemes
            value: root._schemes.indexOf(root.scheme)
            onActivated: index => root.scheme = root._schemes[index]
        }
    ]
}
