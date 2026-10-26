import QtQuick

Item {
    property int available: 0
    property string screenName: ""
    property Bar bar: null
    // Whether it means to show, which its height may follow on a spring.
    property bool present: implicitHeight > 0
}
