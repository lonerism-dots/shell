pragma Singleton

import QtQuick

// One tick for every driver, so one that sets off between two frames steps
// together with those already moving.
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
