#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantMap>
#include <QtQmlIntegration>

// Reads directories and small text files on the thread that draws, for a set
// of files only known while reading them. A single known file is a FileView.
class Files : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit Files(QObject *parent = nullptr);

    // The names of the directories directly in `path`, sorted by name.
    Q_INVOKABLE QStringList directories(const QString &path) const;
    // The file at `path` as { ok, missing, text }.
    Q_INVOKABLE QVariantMap read(const QString &path) const;
};
