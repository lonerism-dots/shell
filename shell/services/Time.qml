pragma Singleton

import QtQuick
import Quickshell

// The time and the date, written by the formats `[clock] time` and
// `[clock] date` in config.toml, with Qt's date and time format tokens.
Singleton {
    id: root

    readonly property string timeFormat: Config.values.clock?.time ?? ""
    readonly property string dateFormat: Config.values.clock?.date ?? ""

    readonly property string time: Qt.formatDateTime(clock.date, root.timeFormat)
    readonly property string date: Qt.formatDateTime(clock.date, root.dateFormat)

    SystemClock {
        id: clock

        // Ticks each second only when a format shows seconds.
        precision: /s/.test(root.timeFormat + root.dateFormat) ? SystemClock.Seconds : SystemClock.Minutes
    }
}
