import QtQuick

// What every item in the bar is given, the same for all of them: the width its
// zone or group has for it, and the name of the screen the bar is on. An item
// takes what it needs from these and sets its own height.
Item {
    property int available: 0
    property string screenName: ""
}
