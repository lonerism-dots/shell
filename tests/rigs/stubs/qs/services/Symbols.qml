pragma Singleton

import QtQuick

// For any name, a ring at FILL 0, as thick as wght and GRAD make it, and a
// disc at FILL 1, so a rig sees which form and axes an icon asks for.
QtObject {
    id: root

    readonly property real _radiusShare: 0.4
    // Of the size, per unit of wght plus GRAD: wght 400 draws a tenth.
    readonly property real _strokeShare: 1 / 4000

    function outline(family, name, axes, size) {
        const center = size / 2;
        const outer = size * root._radiusShare;
        // A circle drawn the other way cuts a hole under the winding fill.
        const circle = (radius, sweep) => `M ${center - radius} ${center} A ${radius} ${radius} 0 1 ${sweep} ${center + radius} ${center} A ${radius} ${radius} 0 1 ${sweep} ${center - radius} ${center} Z `;
        if (axes.FILL === 1)
            return circle(outer, 1);
        const stroke = size * (axes.wght + axes.GRAD) * root._strokeShare;
        return circle(outer, 1) + circle(outer - stroke, 0);
    }
}
