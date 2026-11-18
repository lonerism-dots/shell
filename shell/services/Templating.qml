pragma Singleton

import QtQuick
import Quickshell
import Lonerism

Singleton {
    id: root

    readonly property string _suffix: ".tpl"

    // The template of each file by the file's name, from the first of
    // `directories` that has one.
    function templates(directories) {
        const found = {};
        for (const directory of directories) {
            for (const name of Files.files(directory)) {
                const file = name.slice(0, -root._suffix.length);
                if (name.endsWith(root._suffix) && !found[file])
                    found[file] = `${directory}/${name}`;
            }
        }
        return found;
    }

    // The template at `path` with each {{ name }} and {{ name.form }} that
    // `values` gives as text replaced by it; null without a readable template.
    function fill(path, values) {
        const file = Files.read(path);
        if (!file.ok)
            return null;
        return file.text.replace(/\{\{\s*([\w-]+)(?:\.([\w-]+))?\s*\}\}/g, (placeholder, name, form) => {
            const value = form === undefined ? values[name] : values[name]?.[form];
            return typeof value === "string" ? value : placeholder;
        });
    }
}
