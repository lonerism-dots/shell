pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property bool available: root._found

    property bool _found: true
    // #TODO Add the shell's logo in place of the exclamation mark, once there
    // is one.
    readonly property string _icon: Quickshell.shellDir + "/assets/notification-icon.svg"
    // Latest { title, body } by key.
    property var _waiting: ({})
    // The server's id of the last notification, by key.
    property var _ids: ({})
    property string _sending: ""
    property bool _started: false

    // A later call with the same key replaces the notification of this one.
    function send(key, title, body) {
        root._waiting[key] = {
            title,
            body
        };
        root._sendNext();
    }

    function _sendNext() {
        if (sender.running || root._sending)
            return;
        const key = Object.keys(root._waiting)[0];
        if (key === undefined)
            return;
        const notification = root._waiting[key];
        delete root._waiting[key];
        root._sending = key;
        root._started = false;
        const replacing = root._ids[key] ? ["--replace-id", root._ids[key]] : [];
        sender.command = ["notify-send", "--app-name", "Lonerism", "--icon", root._icon, "--print-id", ...replacing, "--", notification.title, notification.body];
        sender.running = true;
    }

    readonly property Process _sender: Process {
        id: sender

        stdout: StdioCollector {
            onStreamFinished: {
                const id = text.trim();
                if (id)
                    root._ids[root._sending] = id;
                root._sending = "";
                root._sendNext();
            }
        }

        onStarted: {
            root._started = true;
            root._found = true;
        }
        // Without the program there is no `started`, `exited` or stream.
        onRunningChanged: {
            if (running)
                return;
            if (root._started) {
                root._sendNext();
                return;
            }
            root._sending = "";
            root._waiting = {};
            root._found = false;
        }
    }
}
