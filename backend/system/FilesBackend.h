#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantMap>
#include <QtQmlIntegration>

// Reads, writes and removes small text files. Lists what directories hold,
// and moves and removes directories. Works on the thread that draws.
class FilesBackend : public QObject {
    Q_OBJECT
    QML_ELEMENT

public:
    explicit FilesBackend(QObject *parent = nullptr);

    // The names of the directories directly in `path`, sorted by name.
    Q_INVOKABLE QStringList directories(const QString &path) const;
    // The names of the files directly in `path`, sorted by name.
    Q_INVOKABLE QStringList files(const QString &path) const;
    // The file at `path` as { ok, missing, text, reason }.
    Q_INVOKABLE QVariantMap read(const QString &path) const;
    // Replaces the file at `path` with `text` in one step, creating the
    // directories it needs, as { ok, reason }.
    Q_INVOKABLE QVariantMap write(const QString &path, const QString &text) const;
    // Removes the file at `path`, never a directory. A missing file counts as
    // removed.
    Q_INVOKABLE bool remove(const QString &path) const;
    // Renames the file or directory at `path` to `newPath`, which must not
    // exist, creating the parent directories of `newPath`.
    Q_INVOKABLE bool rename(const QString &path, const QString &newPath) const;
    // Removes the directory at `path` with everything in it, never a symlink
    // or a file. A missing directory counts as removed.
    Q_INVOKABLE bool removeDirectory(const QString &path) const;
    // Follows a symlink.
    Q_INVOKABLE bool isFile(const QString &path) const;
};
