pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.services

// One surface on every screen, and the panel and frame it keeps windows out
// of.
Variants {
    id: root

    readonly property int panelWidth: Appearance.scaled(40)
    // `[surface] frameWidth`, from 0 to the panel's width; another value is
    // reported and the default holds.
    readonly property var _frameWidth: Config.values.surface?.frameWidth
    readonly property int frame: Appearance.scaled(root._isFrameWidth(root._frameWidth) ? root._frameWidth : Config.defaults.surface?.frameWidth ?? 0)

    property var _logged: ({})

    on_FrameWidthChanged: root._reportFrameWidth()
    Component.onCompleted: root._reportFrameWidth()

    function _isFrameWidth(value) {
        return typeof value === "number" && value >= 0 && Appearance.scaled(value) <= root.panelWidth;
    }

    function _reportFrameWidth() {
        if (root._frameWidth === undefined || root._isFrameWidth(root._frameWidth) || root._logged[root._frameWidth])
            return;
        root._logged[root._frameWidth] = true;
        // #TODO (logs): report as a notification, once there are any.
        console.warn(`drawers: [surface] frameWidth ${root._frameWidth} is not from 0 to the panel's width; ${Config.defaults.surface?.frameWidth} holds`);
    }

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
