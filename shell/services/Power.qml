pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

// #Warning: Quickshell tells no absence of the daemon; without it `profile`
// reads as Balanced.
Singleton {
    id: root

    enum Profile {
        Saver,
        Balanced,
        Performance
    }

    readonly property int profile: PowerProfiles.profile === PowerProfile.PowerSaver ? Power.Saver : PowerProfiles.profile === PowerProfile.Performance ? Power.Performance : Power.Balanced
}
