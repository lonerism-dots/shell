import QtQuick
import qs.components.motion

Item {
    // Told by the item.

    // Whether it means to show; its place opens and closes after it.
    property bool present: implicitWidth > 0 && implicitHeight > 0
    // The spring its place brings it in and out and resizes it on.
    property var spring: Motion.bouncy

    // Given by its place.

    // Across the bar, the room it is given.
    property int available: 0
    property int orientation: Qt.Vertical
    property string screenName: ""
    // How far its place is open, from 0 to 1.
    property real presence: 0
    // The scale its place draws it at, past 1 on a bouncing spring; for an
    // item that draws itself elsewhere, as its place cannot.
    property real presenceScale: 1
    // Where its place starts along its stack.
    property real offset: 0
}
