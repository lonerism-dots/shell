import QtQuick
import qs.services

QtObject {
    required property string screenName

    readonly property bool fullscreen: Compositor.hasFullscreen(screenName)
}
