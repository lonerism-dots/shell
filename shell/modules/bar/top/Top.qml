import QtQuick
import qs.modules.bar

Zone {
    id: root

    required property string screenName

    Logo {}
    Workspaces {
        screenName: root.screenName
    }
}
