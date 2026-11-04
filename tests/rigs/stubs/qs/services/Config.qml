pragma Singleton

import QtQuick

// Every key missing, so each reader takes its default.
QtObject {
    function value(key, rules) {
        return undefined;
    }
}
