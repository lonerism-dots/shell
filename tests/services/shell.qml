import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// What tests/check-default.sh and tests/check-config.sh read: every value and
// the theme in force as they change, on the real Config, Reporter and Theme.
ShellRoot {
    id: root

    property int limit: 10
    property bool typo: false

    readonly property var width: Config.value("frame.width", {
        min: 0,
        check: width => width <= root.limit
    })
    readonly property var seconds: Config.value("bar.clockSeconds")
    readonly property var date: Config.value("bar.clockDate", root.typo ? {
        mn: 0
    } : {})
    readonly property var opacity: Config.value("surface.opacity", {
        choices: ["theme"],
        min: 0,
        max: 1
    })
    readonly property string state: `${Theme.current} ${Theme.scheme} active=${Theme.content.active} primary=${Theme.content.primary} secondary=${Theme.content.secondary} tertiary=${Theme.content.tertiary} surface=${Theme.surface} ${JSON.stringify(Theme._colors)}`
    readonly property string list: JSON.stringify(Theme.themes)

    onWidthChanged: console.warn(`value frame.width ${root.width}`)
    onSecondsChanged: console.warn(`value bar.clockSeconds ${root.seconds}`)
    onOpacityChanged: console.warn(`value surface.opacity ${root.opacity}`)
    onStateChanged: console.warn(`state ${root.state}`)
    onListChanged: console.warn(`list ${root.list}`)

    Component.onCompleted: {
        console.warn(`value frame.width ${root.width}`);
        console.warn(`value bar.clockSeconds ${root.seconds}`);
        console.warn(`value surface.opacity ${root.opacity}`);
        console.warn(`value bar.clockDate ${root.date}`);
        console.warn(`state ${root.state}`);
        console.warn(`list ${root.list}`);
    }

    IpcHandler {
        target: "rig"

        function setLimit(limit: int): void {
            root.limit = limit;
        }

        function setTypo(): void {
            root.typo = true;
        }
    }
}
