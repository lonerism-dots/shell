#include "FilesBackend.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSaveFile>

FilesBackend::FilesBackend(QObject *parent) : QObject(parent) { }

QStringList FilesBackend::directories(const QString &path) const
{
    return QDir(path).entryList(QDir::Dirs | QDir::NoDotAndDotDot, QDir::Name);
}

QStringList FilesBackend::files(const QString &path) const
{
    return QDir(path).entryList(QDir::Files, QDir::Name);
}

QVariantMap FilesBackend::read(const QString &path) const
{
    QFile file(path);
    const bool ok = file.open(QIODevice::ReadOnly);
    return {
        { QStringLiteral("ok"), ok },
        { QStringLiteral("missing"), !ok && !file.exists() },
        { QStringLiteral("text"), ok ? QString::fromUtf8(file.readAll()) : QString() },
        { QStringLiteral("reason"), ok ? QString() : file.errorString() },
    };
}

QVariantMap FilesBackend::write(const QString &path, const QString &text) const
{
    const QString directory = QFileInfo(path).absolutePath();
    QSaveFile file(path);
    QString reason;
    if (!QDir().mkpath(directory))
        reason = QStringLiteral("the directory %1 cannot be created").arg(directory);
    else if (!file.open(QIODevice::WriteOnly) || file.write(text.toUtf8()) < 0 || !file.commit())
        reason = file.errorString();
    return {
        { QStringLiteral("ok"), reason.isEmpty() },
        { QStringLiteral("reason"), reason },
    };
}

bool FilesBackend::remove(const QString &path) const
{
    const QFileInfo info(path);
    if (info.isDir())
        return false;
    // exists() follows a symlink, so a broken one would look missing.
    if (info.isSymLink())
        return QFile::remove(path);
    return !info.exists() || QFile::remove(path);
}

bool FilesBackend::rename(const QString &path, const QString &newPath) const
{
    // exists() follows a symlink, so a broken one would look missing.
    if (QFileInfo::exists(newPath) || QFileInfo(newPath).isSymLink())
        return false;
    if (!QDir().mkpath(QFileInfo(newPath).absolutePath()))
        return false;
    return QDir().rename(path, newPath);
}

bool FilesBackend::removeDirectory(const QString &path) const
{
    const QFileInfo info(path);
    if (info.isSymLink())
        return false;
    if (!info.exists())
        return true;
    return info.isDir() && QDir(path).removeRecursively();
}

bool FilesBackend::isFile(const QString &path) const
{
    return QFileInfo(path).isFile();
}
