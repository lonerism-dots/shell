import QtQuick
import qs.components.motion

// What comes into its place and goes out of it: it fades in, grows from
// Physics.presenceScale and slides in from `from`, on one spring toward
// `target`, from 0 where it is not there to 1 where it is. Its content goes in
// `contentItem`, which fills it.
Item {
    id: root

    property real target: 1
    property point from: Qt.point(0, 0)

    readonly property real progress: arrival.value
    readonly property Item contentItem: zoom
    default property alias content: zoom.data

    Spring {
        id: arrival

        spec: Physics.presence
        target: root.target
    }

    Component.onCompleted: arrival.jump()

    Fade {
        anchors.fill: parent
        progress: root.progress

        Movement {
            anchors.fill: parent
            progress: root.progress
            from: root.from

            Zoom {
                id: zoom

                anchors.fill: parent
                progress: root.progress
                from: Physics.presenceScale
            }
        }
    }
}
