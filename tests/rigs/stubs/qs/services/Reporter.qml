pragma Singleton

import QtQuick

QtObject {
    id: root

    // Every report, in the order it came, as { category, kind, values }. It
    // is pushed, not assigned: report() runs inside bindings.
    readonly property var reports: []

    function report(category, kind, values) {
        root.reports.push({
            category,
            kind,
            values
        });
    }

    function reset() {
        root.reports.length = 0;
    }
}
