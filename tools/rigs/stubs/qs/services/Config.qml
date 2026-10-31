pragma Singleton

import QtQuick

// Every key missing, so each reader takes its default.
QtObject {
    readonly property var values: ({})

    function addCheck(check) {
    }
}
