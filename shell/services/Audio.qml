pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// The volume of PipeWire's default output.
Singleton {
    id: root

    readonly property PwNode _sink: Pipewire.defaultAudioSink

    readonly property bool present: root._sink?.ready ?? false
    // 1 is the device's full volume; PipeWire lets it go higher.
    readonly property real volume: root.present ? root._sink.audio.volume : 0
    readonly property bool muted: root.present ? root._sink.audio.muted : false

    function setVolume(value) {
        if (root.present && Number.isFinite(value))
            root._sink.audio.volume = Math.max(0, Math.min(1, value));
    }

    function setMuted(value) {
        if (root.present)
            root._sink.audio.muted = value;
    }

    // Quickshell binds a node, which makes it ready, only while a tracker
    // holds it.
    readonly property PwObjectTracker _tracker: PwObjectTracker {
        objects: [root._sink]
    }
}
