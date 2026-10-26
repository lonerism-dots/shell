import QtQuick
import qs.components.motion

Item {
    property int available: 0
    property string screenName: ""
    property Bar bar: null
    // Whether it means to show, which its height may follow on a spring.
    property bool present: implicitHeight > 0
    // How far its zone shows it, from 0 to 1.
    property real presence: 0
    // Where its zone puts its place, from the zone's top.
    property real offset: 0
    // Whether its content comes and goes on its own, so its zone only opens
    // and closes room for it instead of growing and fading it.
    property bool container: false
    // The spring its zone brings it in and out on.
    property var spring: Motion.bouncy
}
