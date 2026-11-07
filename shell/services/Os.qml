pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Lonerism

// The host name is read once, when the shell starts.
Singleton {
    id: root

    readonly property string name: release.name
    readonly property string host: hostName.text().trim()
    readonly property string user: Quickshell.env("USER") ?? ""
    // The path of the system's logo in the icon theme; empty without one.
    readonly property string logo: release.logo ? Quickshell.iconPath(release.logo, true) : ""

    // #TODO: os-release does not give every system a logo the icon theme has;
    // ship the shell's own downloaded logos, and take the other fields from a
    // utility every Linux system has.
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
