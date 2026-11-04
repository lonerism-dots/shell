import QtQuick
import Quickshell
import qs.services

// What tests/check-theme.sh reads: the theme in force as it changes, on the
// real Theme, Config and Reporter.
ShellRoot {
    readonly property string state: `${Theme.current} ${Theme.scheme} active=${Theme.content.active} primary=${Theme.content.primary} secondary=${Theme.content.secondary} tertiary=${Theme.content.tertiary} surface=${Theme.surface} ${JSON.stringify(Theme._colors)}`
    readonly property string list: JSON.stringify(Theme.themes)

    onStateChanged: console.warn(`state ${state}`)
    onListChanged: console.warn(`list ${list}`)

    Component.onCompleted: {
        console.warn(`state ${state}`);
        console.warn(`list ${list}`);
    }
}
