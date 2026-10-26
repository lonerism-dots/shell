import QtQuick
import qs.components.motion

Item {
    property int available: 0
    property string screenName: ""
    property Bar bar: null
    // Whether it means to show, which its height may follow on a spring.
    property bool present: implicitHeight > 0
    // The spring its zone brings it in and out on.
    property var spring: Motion.bouncy
}
