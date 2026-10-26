pragma Singleton

import QtQuick

// A spring is a perceptual duration in seconds and a bounce, as SwiftUI's
// Spring(duration:bounce:); see Spring.js.
QtObject {
    // --- SPRINGS ---

    // SwiftUI's interactiveSpring, smooth, snappy and bouncy.
    readonly property var interactive: ({ duration: 0.15, bounce: 0 })
    readonly property var smooth: ({ duration: 0.5, bounce: 0 })
    readonly property var snappy: ({ duration: 0.5, bounce: 0.15 })
    readonly property var bouncy: ({ duration: 0.5, bounce: 0.3 })

    // --- REST ---

    // In the unit of the value; this one suits a value from 0 to 1.
    readonly property real restDistance: 0.001
}
