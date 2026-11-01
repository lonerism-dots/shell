pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Lonerism

Singleton {
    id: root

    readonly property var _messages: Json.read(messages.text()).value ?? ({})
    // Reported texts in the order they came, by category.
    readonly property var _reported: ({})
    readonly property var _queue: []

    // `values` fills the placeholders of the message `kind` of `category`.
    // #Warning: this runs inside bindings on the config's values, so it assigns
    // no property: an assignment here would evaluate those bindings again.
    function report(category, kind, values) {
        const template = root._messages[category]?.[kind];
        if (!template) {
            console.warn(`reporter: no message ${category}.${kind}`);
            return;
        }
        const text = template.replace(/\{(\w+)\}/g, (placeholder, name) => values?.[name] ?? placeholder);
        const reported = root._reported[category] ?? (root._reported[category] = []);
        if (reported.includes(text))
            return;
        reported.push(text);
        console.warn(`${category}: ${text}`);
        root._queue.push({
            category,
            kind,
            text
        });
        Qt.callLater(root._notify);
    }

    // Lets the reported messages of `category` be reported again.
    function forget(category) {
        delete root._reported[category];
    }

    function _notify() {
        const groups = new Set();
        while (root._queue.length > 0) {
            const {
                category,
                kind,
                text
            } = root._queue.shift();
            const message = root._messages[category];
            if (message.grouped)
                groups.add(category);
            else
                Notifications.send(`${category}.${kind}`, message.title, text);
        }
        for (const category of groups) {
            const reported = root._reported[category];
            if (reported)
                Notifications.send(category, root._messages[category].title, reported.join("\n"));
        }
    }

    readonly property bool _canNotify: Notifications.available

    on_CanNotifyChanged: {
        if (!root._canNotify)
            root.report("other", "noNotifier");
    }

    readonly property FileView _messagesFile: FileView {
        id: messages

        path: Quickshell.shellDir + "/assets/messages.json"
        blockLoading: true
    }
}
