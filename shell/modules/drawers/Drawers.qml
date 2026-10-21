pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components

// One surface on every screen, and the panel and frame it keeps windows out
// of.
Variants {
    id: root

    readonly property int panelWidth: Appearance.scaled(40)
    readonly property int frame: Appearance.scaled(6)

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
                size: modelData === "left" ? root.panelWidth : root.frame
            }
        }

        ContentWindow {
            screen: scope.modelData
            screenName: scope.modelData.name
            panelWidth: root.panelWidth
            frame: root.frame
        }
    }
}
