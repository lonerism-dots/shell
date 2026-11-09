pragma Singleton

import QtQuick
import Quickshell
import Lonerism

Singleton {
    id: root

    // The icon `name` of `family` at `axes`, a value by axis tag such as
    // { FILL: 1, wght: 400 }, as an SVG path in pixels of an em `size` high:
    // y down, the em from (0, 0) to (size, size). Empty when the font or the
    // icon is missing.
    function outline(family, name, axes, size) {
        return root._backend.outline(family, name, axes, size);
    }

    readonly property SymbolsBackend _backend: SymbolsBackend {}
}
