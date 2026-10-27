pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.components.motion

Item {
    id: root

    required property var key
    required property BarItem item
    // Made by its stack's delegate, so destroyed with its place.
    required property bool owned
    required property bool arriving

    // Set by its stack.
    property bool vertical: true
    property int available: 0
    property string screenName: ""
    property real at: 0
    property bool going: false
    // Kept open while what holds its stack takes it away.
    property bool held: false

    readonly property bool present: !root.going && root.item.present
    // From 0 to 1; the places after it stand on it.
    readonly property real presence: Math.max(0, Math.min(1, opening.value))
    readonly property bool full: opening.value === 1
    // Along the stack, the item's whole size, kept while it means to show.
    property real size: 0
    // Along the stack, its room now. It stops at its size on the way there,
    // so the places after it do not overshoot.
    readonly property real extent: root.size >= root._from ? Math.min(resize.value, root.size) : Math.max(resize.value, root.size)

    // Across the stack, the item's whole size, kept as `size` is.
    property real _across: 0
    // The extent it set off from, which gives the way it goes.
    property real _from: 0
    property bool _sized: false
    readonly property bool _open: root.present || root.held
    // Unclamped, so a bouncing spring overshoots the item's size but not the
    // room the others stand on.
    readonly property real _scale: BarTokens.absentShare + (1 - BarTokens.absentShare) * opening.value

    signal gone

    function release() {
        if (!root.held)
            return;
        root.held = false;
        opening.snap();
        root._leave();
    }

    function _leave() {
        if (root.going && opening.settled && opening.value === 0)
            root.gone();
    }

    // A closed place, or one given its first size, takes a size at once; an
    // open one grows to it.
    function _keep() {
        if (!root.present || root.item.implicitWidth <= 0 || root.item.implicitHeight <= 0)
            return;
        root._from = root.extent;
        root.size = root.vertical ? root.item.implicitHeight : root.item.implicitWidth;
        root._across = root.vertical ? root.item.implicitWidth : root.item.implicitHeight;
        if (root.presence === 0 || !root._sized) {
            resize.snap();
            root._from = root.size;
        }
        root._sized = true;
    }

    x: root.vertical ? 0 : root.at
    y: root.vertical ? root.at : 0
    width: root.vertical ? root.available : root.extent
    height: root.vertical ? root.extent : root.available

    onGoingChanged: root._leave()
    // An item's width and height change one after the other, so it means to
    // show only after the second.
    onPresentChanged: root._keep()
    onVerticalChanged: root._keep()

    Component.onCompleted: {
        if (root.arriving)
            opening.launch(0, 0);
        root._keep();
    }

    // After the place, so its bindings never read a destroyed item.
    Component.onDestruction: {
        if (root.owned)
            root.item.destroy();
    }

    Animatable {
        id: opening

        to: root._open ? 1 : 0
        spring: root.item.spring
        onSettledChanged: root._leave()
    }

    Animatable {
        id: resize

        to: root.size
        spring: root.item.spring
    }

    Connections {
        target: root.item

        function onImplicitWidthChanged() {
            root._keep();
        }

        function onImplicitHeightChanged() {
            root._keep();
        }
    }

    // Blur draws the content without its own scale and opacity, so they are
    // set around both.
    Item {
        anchors.fill: parent
        scale: root._scale
        opacity: root.presence

        Item {
            id: content

            anchors.fill: parent
        }

        Blur {
            source: content
            mask: content
            shown: !root._open
            spring: Motion.quick
            strength: Motion.Subtle
        }
    }

    Binding {
        target: root.item
        property: "parent"
        value: content
    }

    // Centered by its kept size, so it stays in place while it goes.
    Binding {
        target: root.item
        property: "x"
        value: Math.round((root.width - (root.vertical ? root._across : root.size)) / 2)
    }

    Binding {
        target: root.item
        property: "y"
        value: Math.round((root.height - (root.vertical ? root.size : root._across)) / 2)
    }

    Binding {
        target: root.item
        property: "available"
        value: root.available
    }

    Binding {
        target: root.item
        property: "orientation"
        value: root.vertical ? Qt.Vertical : Qt.Horizontal
    }

    Binding {
        target: root.item
        property: "screenName"
        value: root.screenName
    }

    Binding {
        target: root.item
        property: "presence"
        value: root.presence
    }

    Binding {
        target: root.item
        property: "presenceScale"
        value: root._scale
    }

    Binding {
        target: root.item
        property: "offset"
        value: root.at
    }

    Binding {
        target: root.item
        property: "enabled"
        value: root.present
    }
}
