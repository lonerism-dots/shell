pragma ComponentBehavior: Bound

import QtQuick
import qs.components.motion

// Shows `value` through `delegate`, which takes it as `required property var
// value`. A new `key` brings the value in as a new copy, sharpening, fading in
// and growing from Physics.changeScale, while the one before leaves the same
// way back, each on a Physics.presence spring of its own; under the same
// key the value changes in place. The value is its own key unless one is
// given. As large as the newest copy, with every copy centered in it, or along
// its start with `alignment` Qt.AlignLeft.
Item {
    id: root

    property var value
    property var key: root.value
    property int alignment: Qt.AlignHCenter
    required property Component delegate

    property Item _newest: null
    property bool _ready: false

    implicitWidth: root._newest?.content?.implicitWidth ?? 0
    implicitHeight: root._newest?.content?.implicitHeight ?? 0

    function _show(arriving) {
        if (root._newest)
            root._newest.leaving = true;
        root._newest = copy.createObject(root, { key: root.key, value: root.value, arriving: arriving });
    }

    // Once the key and the value that change together have both changed.
    function _follow() {
        if (root._newest?.key === root.key)
            root._newest.value = root.value;
        else
            root._show(true);
    }

    onValueChanged: {
        if (root._ready)
            Qt.callLater(root._follow);
    }

    onKeyChanged: {
        if (root._ready)
            Qt.callLater(root._follow);
    }

    Component.onCompleted: {
        root._ready = true;
        root._show(false);
    }

    Component {
        id: copy

        Item {
            id: shown

            required property var key
            property var value
            required property bool arriving
            property bool leaving: false
            property Item content: null

            x: root.alignment === Qt.AlignLeft ? 0 : Math.round((root.width - shown.width) / 2)
            y: Math.round((root.height - shown.height) / 2)
            width: shown.content?.implicitWidth ?? 0
            height: shown.content?.implicitHeight ?? 0

            Spring {
                id: spring

                spec: Physics.presence
                target: shown.leaving ? 0 : 1
                onSettledChanged: {
                    if (spring.settled && shown.leaving)
                        shown.destroy();
                }
            }

            Component.onCompleted: {
                if (!shown.arriving)
                    spring.jump();
                shown.content = root.delegate.createObject(zoom, { value: Qt.binding(() => shown.value) });
            }

            Fade {
                anchors.fill: parent
                progress: spring.value

                Blur {
                    anchors.fill: parent
                    progress: spring.value
                    radius: Physics.changeBlur

                    Zoom {
                        id: zoom

                        anchors.fill: parent
                        progress: spring.value
                        from: Physics.changeScale
                    }
                }
            }
        }
    }
}
