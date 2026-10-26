pragma Singleton

import QtQuick

// A spring is a stiffness for a unit mass, in 1/s², and a damping ratio.
QtObject {
    id: root

    // The steps of Blur, Deform and Inertial.
    enum Strength {
        Subtle,
        Regular,
        Strong
    }

    // --- SPRINGS ---

    // -- Spatial: position, size, shape --

    readonly property var fastSpatial: ({ stiffness: 800, dampingRatio: 0.6 })
    readonly property var defaultSpatial: ({ stiffness: 380, dampingRatio: 0.8 })
    readonly property var slowSpatial: ({ stiffness: 200, dampingRatio: 0.8 })

    // -- Effects: opacity, color, blur --

    readonly property var fastEffects: ({ stiffness: 3800, dampingRatio: 1 })
    readonly property var defaultEffects: ({ stiffness: 1600, dampingRatio: 1 })
    readonly property var slowEffects: ({ stiffness: 800, dampingRatio: 1 })

    // --- TRAIL ---

    // The trailing end of a mark that stretches as it moves: 1.5 times slower
    // than defaultSpatial, and a spring's time goes as 1 / sqrt(stiffness).
    readonly property var trail: ({ stiffness: root.defaultSpatial.stiffness / 2.25, dampingRatio: root.defaultSpatial.dampingRatio })

    // --- GROWTH ---

    readonly property var growth: ({ stiffness: root.defaultSpatial.stiffness, dampingRatio: 0.6 })

    // --- PRESENCE ---

    readonly property var presence: ({ stiffness: root.defaultSpatial.stiffness, dampingRatio: 1 })
    readonly property real presenceScale: 0.6

    // --- CHANGE ---

    readonly property real changeScale: 0.95

    // --- GRAB ---

    readonly property var grab: ({ stiffness: root.defaultSpatial.stiffness, dampingRatio: 0.6 })
    readonly property real grabScale: 1.3
    readonly property real grabOpacity: 0.75

    // --- BLUR ---

    // The width an edge fades over, from 10 to 90 %, as a share of the length
    // blurred across, by Strength.
    readonly property list<real> blur: [1 / 6, 1 / 2, 3 / 2]

    // --- INERTIA ---

    // In 1/s, by Strength: the velocity falls by e^(-friction · t), and a
    // thrown value glides velocity / friction.
    readonly property list<real> friction: [24, 12, 6]

    // --- DEFORMATION ---

    // The stretch along the motion per length of the item a second, by
    // Strength.
    readonly property list<real> stretch: [0.0015, 0.003, 0.006]
    readonly property real deformMaxStretch: 0.35
    // A damping of 16 1/s as a ratio: c / (2√k).
    readonly property var deform: ({ stiffness: 200, dampingRatio: 16 / (2 * Math.sqrt(200)) })

    // --- REST ---

    // In the unit of the value a driver moves; this one suits a progress from 0
    // to 1.
    readonly property real restDistance: 0.001

    // --- CONVERSION ---

    // A spring that swings once in `duration` ms; `bounce` runs from 0, no
    // overshoot, to below 1, and the damping ratio is 1 - bounce.
    function spring(duration, bounce) {
        const frequency = 2 * Math.PI / (duration / 1000);
        return {
            stiffness: frequency * frequency,
            dampingRatio: 1 - bounce
        };
    }
}
