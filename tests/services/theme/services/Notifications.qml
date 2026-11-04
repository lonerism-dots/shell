pragma Singleton

import QtQuick
import Quickshell

Singleton {
    readonly property bool available: true

    function send(key, title, body) {
        console.warn(`notification ${key}: ${title}: ${body}`);
    }
}
