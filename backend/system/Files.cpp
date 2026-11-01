#include "Files.h"

#include <QDir>
#include <QFile>

Files::Files(QObject *parent)
    : QObject(parent)
{
}

QStringList Files::directories(const QString &path) const
{
    return QDir(path).entryList(QDir::Dirs | QDir::NoDotAndDotDot, QDir::Name);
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
