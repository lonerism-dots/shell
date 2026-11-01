pragma Singleton

import QtQuick
import Quickshell

// Names of days and months follow the system's language.
Singleton {
    id: root

    readonly property bool _date: Config.value("bar.clockDate") ?? false
    readonly property bool _seconds: Config.value("bar.clockSeconds") ?? false
    readonly property bool _twelveHour: Config.value("locale.twelveHour") ?? false

    // #Error: after a reload the log may have "Unable to assign [undefined]"
    // here, as at every binding on Config.value; the cause is not known.
    readonly property list<string> lines: [
        Qt.formatDateTime(clock.date, root._twelveHour ? "h" : "HH"),
        Qt.formatDateTime(clock.date, "mm"),
        ...(root._seconds ? [Qt.formatDateTime(clock.date, "ss")] : []),
        ...(root._twelveHour ? [Qt.formatDateTime(clock.date, "ap")] : []),
        ...(root._date ? [Qt.formatDateTime(clock.date, "d")] : [])
    ]
    // The lines in one: the hours, the minutes and the seconds joined by
    // colons, the rest after them.
    readonly property string line: [
        root.lines.slice(0, root._seconds ? 3 : 2).join(":"),
        ...root.lines.slice(root._seconds ? 3 : 2)
    ].join(" ")

    SystemClock {
        id: clock

        precision: root._seconds ? SystemClock.Seconds : SystemClock.Minutes
    }
}
