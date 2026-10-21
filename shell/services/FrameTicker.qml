pragma Singleton

import QtQuick

// One frame step for every moving driver: a driver that sets off between two
// frames takes its first step on the next one, together with the drivers
// already moving. Runs only while at least one driver has joined.
QtObject {
    id: root

    // Seconds since the previous frame.
    signal ticked(real seconds)

    property int _joined: 0

    function join() {
        root._joined++;
    }

    function leave() {
        root._joined--;
    }

    readonly property FrameAnimation _frames: FrameAnimation {
        running: root._joined > 0
        onTriggered: root.ticked(frameTime)
    }
}
