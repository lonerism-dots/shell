pragma Singleton

import QtQuick
import Quickshell

// Sizes in whole pixels.
Singleton {
    // The whole size nearest to `size` with the parity of `within`, so that it
    // centers in `within` with whole pixels on both sides.
    function fit(size, within) {
        const whole = Math.round(size);
        if ((within - whole) % 2 === 0)
            return whole;
        return size >= whole ? whole + 1 : whole - 1;
    }
}
