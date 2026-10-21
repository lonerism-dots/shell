pragma Singleton

import QtQuick
import Quickshell

// The time and the date as the clock shows them, a line each, by the keys of
// `[clock]` in config.toml. Names of days and months follow the system's
// language.
Singleton {
    id: root

    readonly property bool _date: Config.values.clock?.date ?? false
    readonly property bool _seconds: Config.values.clock?.seconds ?? false
    readonly property bool _twelveHour: Config.values.clock?.twelveHour ?? false

    // Hours, minutes, then the seconds, am or pm and the day of the month when
    // the keys ask for them.
    // #Error: after a reload the log may have "Unable to assign [undefined]"
    // here, as at every binding on Config.values; what leaves Config.values
    // undefined then is not known.
    readonly property list<string> lines: [
        Qt.formatDateTime(clock.date, root._twelveHour ? "h" : "HH"),
        Qt.formatDateTime(clock.date, "mm"),
        ...(root._seconds ? [Qt.formatDateTime(clock.date, "ss")] : []),
        ...(root._twelveHour ? [Qt.formatDateTime(clock.date, "ap")] : []),
        ...(root._date ? [Qt.formatDateTime(clock.date, "d")] : [])
    ]

    SystemClock {
        id: clock

        precision: root._seconds ? SystemClock.Seconds : SystemClock.Minutes
    }
}
