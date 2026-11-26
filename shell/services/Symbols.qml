pragma Singleton

import QtQuick
import Quickshell
import Lonerism as Plugin

Singleton {
    id: root

    // The icon `name` of `family` at `axes`, a value by axis tag such as
    // { FILL: 1, wght: 400 }, as an SVG path in pixels of an em `size` high:
    // y down, the em from (0, 0) to (size, size). Empty when the font or the
    // icon is missing.
    function outline(family, name, axes, size) {
        return root._symbols.outline(family, name, axes, size);
    }

    readonly property Plugin.Symbols _symbols: Plugin.Symbols {}
}
