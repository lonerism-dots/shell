#include "OsRelease.h"

#include <QFile>
#include <QStringList>

OsRelease::OsRelease(QObject *parent)
    : QObject(parent)
{
}

QString OsRelease::path() const
{
    return m_path;
}

void OsRelease::setPath(const QString &path)
{
    if (path == m_path)
        return;
    m_path = path;

    QString text;
    QFile file(path);
    if (file.open(QIODevice::ReadOnly))
        text = QString::fromUtf8(file.readAll());
    m_name = field(text, QStringLiteral("NAME"));
    m_logo = field(text, QStringLiteral("LOGO"));
    emit changed();
}

QString OsRelease::name() const
{
    return m_name;
}

QString OsRelease::logo() const
{
    return m_logo;
}

// os-release writes one KEY=value per line, the value bare or in single or
// double quotes; a line starting with # is a comment.
QString OsRelease::field(const QString &text, const QString &key)
{
    const QString prefix = key + QLatin1Char('=');
    for (const QString &line : text.split(QLatin1Char('\n'))) {
        const QString trimmed = line.trimmed();
        if (!trimmed.startsWith(prefix))
            continue;
        QString value = trimmed.mid(prefix.size());
        if (value.size() >= 2
            && (value.front() == QLatin1Char('"') || value.front() == QLatin1Char('\''))
            && value.back() == value.front())
            value = value.mid(1, value.size() - 2);
        return value;
    }
    return {};
}
