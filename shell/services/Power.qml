pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

// The power profile power-profiles-daemon keeps.
// #Warning: Quickshell tells no absence of the daemon; without it `profile`
// reads as "balanced".
Singleton {
    id: root

    // "saver", "balanced" or "performance".
    readonly property string profile: PowerProfiles.profile === PowerProfile.PowerSaver ? "saver" : PowerProfiles.profile === PowerProfile.Performance ? "performance" : "balanced"
}
