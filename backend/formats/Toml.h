#pragma once

#include <QHash>
#include <QObject>
#include <QString>
#include <QVariantMap>
#include <QtQmlIntegration>

// Reads TOML into Qt values: a table is a QVariantMap, an array a
// QVariantList, an integer a qint64, a date or a time its text.
class Toml : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    struct Document {
        bool ok = false;
        QVariantMap value;
        // Each key's line, from 1, by its dotted path.
        QHash<QString, int> lines;
        int errorLine = 0;
        QString reason;
    };

    explicit Toml(QObject *parent = nullptr);

    static Document parse(const QString &text);

    Q_INVOKABLE QVariantMap read(const QString &text) const;
};
