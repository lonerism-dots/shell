pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// One surface on every screen, and the strip it keeps windows out of.
Variants {
    id: root

    readonly property int stripHeight: 22

    model: Quickshell.screens

    Scope {
        id: scope

        required property ShellScreen modelData

        Exclusion {
            screen: scope.modelData
            stripHeight: root.stripHeight
        }

        ContentWindow {
            screen: scope.modelData
            stripHeight: root.stripHeight
        }
    }
}
