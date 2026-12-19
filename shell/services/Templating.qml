pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property string _suffix: ".tpl"

    // The first template for each output filename wins.
    function templates(paths) {
        const found = Object.create(null);
        for (const path of paths) {
            const name = path.split("/").pop();
            const file = name.slice(0, -root._suffix.length);
            if (name.endsWith(root._suffix) && !found[file])
                found[file] = path;
        }
        return found;
    }

    // The template at `path` with each {{ name }} and {{ name.form }} that
    // `values` gives as text replaced by it. Null without a readable template.
    function fill(path, values) {
        const file = Files.read(path);
        if (!file.ok)
            return null;
        return file.text.replace(/\{\{\s*([\w-]+)(?:\.([\w-]+))?\s*\}\}/g, (placeholder, name, form) => {
            if (!Object.prototype.hasOwnProperty.call(values, name))
                return placeholder;
            const color = values[name];
            const value = form === undefined ? color : color && Object.prototype.hasOwnProperty.call(color, form) ? color[form] : undefined;
            return typeof value === "string" ? value : placeholder;
        });
    }
}
