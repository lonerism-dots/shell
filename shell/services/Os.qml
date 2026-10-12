pragma Singleton

import QtQuick
import Quickshell
import Lonerism

// The operating system, as /etc/os-release names it.
Singleton {
    id: root

    readonly property string name: release.name
    // The path of the system's logo in the icon theme; empty without one.
    readonly property string logo: release.logo ? Quickshell.iconPath(release.logo, true) : ""

    readonly property OsRelease _release: OsRelease {
        id: release

        path: "/etc/os-release"
    }
}
