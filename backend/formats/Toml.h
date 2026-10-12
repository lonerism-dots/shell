#pragma once

#include <QHash>
#include <QString>
#include <QVariantMap>

// Reads TOML into Qt values: a table is a QVariantMap, an array a
// QVariantList, an integer a qint64, a date or a time its text.
class Toml final {
public:
    struct Document {
        bool ok = false;
        QVariantMap value;
        // Each key's line, from 1, by its dotted path.
        QHash<QString, int> lines;
        int errorLine = 0;
        QString reason;
    };

    static Document parse(const QString &text);
};
