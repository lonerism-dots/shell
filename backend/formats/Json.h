#pragma once

#include <QObject>
#include <QString>
#include <QVariantMap>
#include <QtQmlIntegration>

// Reads JSON into Qt values.
class Json : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit Json(QObject *parent = nullptr);

    // The document of `text` as { ok, value, errorLine, reason }; errorLine
    // counts from 1 and is 0 without an error.
    Q_INVOKABLE QVariantMap read(const QString &text) const;
};
