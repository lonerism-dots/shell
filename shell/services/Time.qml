pragma Singleton

import QtQuick
import Quickshell

// Names of days and months follow the system's language.
Singleton {
    id: root

    readonly property bool _date: Config.value("bar.clockDate") ?? false
    readonly property bool _seconds: Config.value("bar.clockSeconds") ?? false
    readonly property string _hourFormat: Config.value("locale.hourFormat", {
        choices: ["auto", "12", "24"]
    }) ?? "auto"
    readonly property bool _localeTwelveHour: /a/i.test(Qt.locale().timeFormat(Locale.ShortFormat).replace(/'[^']*'/g, ""))
    readonly property bool _twelveHour: root._hourFormat === "12" || root._hourFormat === "auto" && root._localeTwelveHour

    readonly property list<string> lines: [
        root._twelveHour ? Qt.formatDateTime(clock.date, "hh AP").split(" ")[0] : Qt.formatDateTime(clock.date, "HH"),
        Qt.formatDateTime(clock.date, "mm"),
        ...(root._seconds ? [Qt.formatDateTime(clock.date, "ss")] : []),
        ...(root._twelveHour ? [Qt.formatDateTime(clock.date, "AP")] : []),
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
