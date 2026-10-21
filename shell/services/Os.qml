pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Lonerism

// The operating system, as /etc/os-release names it, the machine's host name
// as the kernel has it when the shell starts, and the user.
Singleton {
    id: root

    readonly property string name: release.name
    readonly property string host: hostName.text().trim()
    readonly property string user: Quickshell.env("USER") ?? ""
    // The path of the system's logo in the icon theme; empty without one.
    readonly property string logo: release.logo ? Quickshell.iconPath(release.logo, true) : ""

    readonly property OsRelease _release: OsRelease {
        id: release

        path: "/etc/os-release"
    }

    readonly property FileView _hostName: FileView {
        id: hostName

        path: "/proc/sys/kernel/hostname"
        blockLoading: true
        printErrors: false
    }
}
