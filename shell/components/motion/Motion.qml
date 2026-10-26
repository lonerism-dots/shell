pragma Singleton

import QtQuick

// A spring is a perceptual duration in seconds and a bounce, as SwiftUI's
// Spring(duration:bounce:); see Spring.js.
QtObject {
    id: root

    // The steps of a Morph's stretch and blend.
    enum Strength {
        None,
        Subtle,
        Regular,
        Strong
    }

    // --- SPRINGS ---

    // SwiftUI's interactiveSpring, smooth, snappy and bouncy.
    readonly property var interactive: ({ duration: 0.15, bounce: 0 })
    readonly property var smooth: ({ duration: 0.5, bounce: 0 })
    readonly property var snappy: ({ duration: 0.5, bounce: 0.15 })
    readonly property var bouncy: ({ duration: 0.5, bounce: 0.3 })
    readonly property var quick: ({ duration: 0.3, bounce: 0 }) // Not recommended.

    // In seconds: how far a part of a motion ends behind another on the same
    // spring.
    readonly property real lag: 0.1

    function behind(spring) {
        return { duration: spring.duration + root.lag, bounce: spring.bounce };
    }

    function ahead(spring) {
        return { duration: spring.duration - root.lag, bounce: spring.bounce };
    }

    // --- STRETCH ---

    // The stretch along the motion per length of the shape a second, by
    // Strength.
    readonly property list<real> stretch: [0, 0.0015, 0.003, 0.006]
    readonly property real maxStretch: 0.35

    // --- BLEND ---

    // The width of the band two shapes flow into each other over, as a share
    // of the shorter side of the smaller one, by Strength.
    readonly property list<real> blend: [0, 0.25, 0.5, 1]

    // --- REST ---

    // In the unit of the value; this one suits a value from 0 to 1.
    readonly property real restDistance: 0.001
}
