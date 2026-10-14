pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// One surface on every screen, and the strip and frame it keeps windows out
// of.
Variants {
    id: root

    readonly property int stripHeight: 26
    readonly property int frame: 10

    model: Quickshell.screens

    Scope {
        id: scope

        required property ShellScreen modelData

        Variants {
            model: ["top", "right", "bottom", "left"]

            Exclusion {
                required property string modelData

                screen: scope.modelData
                edge: modelData
                size: modelData === "top" ? root.stripHeight : root.frame
            }
        }

        ContentWindow {
            screen: scope.modelData
            stripHeight: root.stripHeight
            frame: root.frame
        }
    }
}
