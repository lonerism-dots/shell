#include "Files.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSaveFile>

Files::Files(QObject *parent) : QObject(parent) { }

QStringList Files::directories(const QString &path) const
{
    return QDir(path).entryList(QDir::Dirs | QDir::NoDotAndDotDot, QDir::Name);
}

QStringList Files::files(const QString &path) const
{
    return QDir(path).entryList(QDir::Files, QDir::Name);
}

QVariantMap Files::read(const QString &path) const
{
    QFile file(path);
    const bool missing = !file.exists();
    const bool ok = !missing && file.open(QIODevice::ReadOnly);
    return {
        { QStringLiteral("ok"), ok },
        { QStringLiteral("missing"), missing },
        { QStringLiteral("text"), ok ? QString::fromUtf8(file.readAll()) : QString() },
    };
}

QVariantMap Files::write(const QString &path, const QString &text) const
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

bool Files::remove(const QString &path) const
{
    const QFileInfo info(path);
    if (info.isDir())
        return false;
    // exists() follows a symlink, so a broken one would look missing.
    if (info.isSymLink())
        return QFile::remove(path);
    return !info.exists() || QFile::remove(path);
}

bool Files::rename(const QString &path, const QString &newPath) const
{
    // exists() follows a symlink, so a broken one would look missing.
    if (QFileInfo::exists(newPath) || QFileInfo(newPath).isSymLink())
        return false;
    if (!QDir().mkpath(QFileInfo(newPath).absolutePath()))
        return false;
    return QDir().rename(path, newPath);
}

bool Files::removeDirectory(const QString &path) const
{
    const QFileInfo info(path);
    if (info.isSymLink())
        return false;
    if (!info.exists())
        return true;
    return info.isDir() && QDir(path).removeRecursively();
}
