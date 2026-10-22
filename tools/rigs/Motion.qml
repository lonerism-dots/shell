pragma ComponentBehavior: Bound

import QtQuick
import qs.components.motion

// A click opens or closes both: on the left a card that moves in with a fade,
// a blur and its deformation; on the right a pill that morphs into a panel.
Window {
    id: root

    property bool open: false
    readonly property real travel: 160

    visible: true
    width: 720
    height: 480
    color: "#100f0f"

    Spring {
        id: place

        spec: Physics.defaultSpatial
        target: root.open ? 1 : 0
    }

    Spring {
        id: shown

        spec: Physics.defaultEffects
        target: root.open ? 1 : 0
    }

    Fade {
        progress: shown.value
        x: 60
        y: 140
        width: 240
        height: 160

        Blur {
            progress: shown.value
            strength: Physics.Subtle
            anchors.fill: parent

            Movement {
                progress: place.value
                from: Qt.point(0, -root.travel)
                anchors.fill: parent

                Deform {
                    velocity: Qt.point(0, place.velocity * root.travel)
                    anchors.fill: parent

                    Rectangle {
                        anchors.fill: parent
                        radius: 28
                        color: "#da702c"
                    }
                }
            }
        }
    }

    Morph {
        id: morph

        progress: place.value
        from: Qt.rect(460, 40, 120, 32)
        to: Qt.rect(400, 40, 240, 320)
        fromRadius: 16
        toRadius: 28

        Rectangle {
            anchors.fill: parent
            radius: morph.radius
            color: "#282726"
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.open = !root.open
    }
}
