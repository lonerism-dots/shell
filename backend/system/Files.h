#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantMap>
#include <QtQmlIntegration>

// Lists what directories hold and reads, writes and removes small text files
// on the thread that draws, for a set of files only known while working with
// them. A single known file is a FileView.
class Files : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit Files(QObject *parent = nullptr);

    // The names of the directories directly in `path`, sorted by name.
    Q_INVOKABLE QStringList directories(const QString &path) const;
    // The names of the files directly in `path`, sorted by name.
    Q_INVOKABLE QStringList files(const QString &path) const;
    // The file at `path` as { ok, missing, text }.
    Q_INVOKABLE QVariantMap read(const QString &path) const;
    // Replaces the file at `path` with `text` in one step, creating the
    // directories it needs, as { ok, reason }.
    Q_INVOKABLE QVariantMap write(const QString &path, const QString &text) const;
    // Removes the file at `path`, never a directory. A missing file counts as
    // removed.
    Q_INVOKABLE bool remove(const QString &path) const;
};
