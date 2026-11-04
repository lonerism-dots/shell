import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// What tests/check-config.sh reads: every value as it changes, on the real
// Config and Reporter.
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

    onWidthChanged: console.warn(`value frame.width ${root.width}`)
    onSecondsChanged: console.warn(`value bar.clockSeconds ${root.seconds}`)
    onOpacityChanged: console.warn(`value surface.opacity ${root.opacity}`)

    Component.onCompleted: {
        console.warn(`value frame.width ${root.width}`);
        console.warn(`value bar.clockSeconds ${root.seconds}`);
        console.warn(`value surface.opacity ${root.opacity}`);
        console.warn(`value bar.clockDate ${root.date}`);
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
