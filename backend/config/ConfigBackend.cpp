#include "ConfigBackend.h"

#include "Toml.h"

#include <algorithm>

#include <QFile>
#include <QFileInfo>

namespace {

enum class Kind { Table, Array, Text, Integer, Number, Boolean, Other };

Kind kindOf(const QVariant &value)
{
    switch (value.typeId()) {
    case QMetaType::QVariantMap:
        return Kind::Table;
    case QMetaType::QVariantList:
        return Kind::Array;
    case QMetaType::QString:
        return Kind::Text;
    case QMetaType::LongLong:
        return Kind::Integer;
    case QMetaType::Double:
        return Kind::Number;
    case QMetaType::Bool:
        return Kind::Boolean;
    default:
        return Kind::Other;
    }
}

QString nameOf(Kind kind)
{
    switch (kind) {
    case Kind::Table:
        return QStringLiteral("a table");
    case Kind::Array:
        return QStringLiteral("an array");
    case Kind::Text:
        return QStringLiteral("text");
    case Kind::Integer:
        return QStringLiteral("a whole number");
    case Kind::Number:
        return QStringLiteral("a number");
    case Kind::Boolean:
        return QStringLiteral("true or false");
    default:
        return QStringLiteral("a date or a time");
    }
}

// A whole number stands for a number, as a person writes 1 for 1.0.
bool fits(const QVariant &value, const QVariant &reference)
{
    const Kind kind = kindOf(value);
    const Kind wanted = kindOf(reference);
    if (kind == wanted)
        return true;
    return kind == Kind::Integer && wanted == Kind::Number;
}

bool readText(const QString &path, QString &text)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly))
        return false;
    text = QString::fromUtf8(file.readAll());
    return true;
}

}

ConfigBackend::ConfigBackend(QObject *parent)
    : QObject(parent)
{
    connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, &ConfigBackend::load);
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, &ConfigBackend::load);
}

QString ConfigBackend::defaultsPath() const
{
    return m_defaultsPath;
}

void ConfigBackend::setDefaultsPath(const QString &path)
{
    if (path == m_defaultsPath)
        return;
    m_defaultsPath = path;
    emit defaultsPathChanged();
    load();
}

QString ConfigBackend::userPath() const
{
    return m_userPath;
}

QVariantMap ConfigBackend::alternatives() const
{
    return m_alternatives;
}

void ConfigBackend::setAlternatives(const QVariantMap &alternatives)
{
    if (alternatives == m_alternatives)
        return;
    m_alternatives = alternatives;
    emit alternativesChanged();
    load();
}

void ConfigBackend::setUserPath(const QString &path)
{
    if (path == m_userPath)
        return;
    m_userPath = path;
    emit userPathChanged();
    load();
}

QVariantMap ConfigBackend::values() const
{
    return m_values;
}

QVariantMap ConfigBackend::defaults() const
{
    return m_defaults;
}

QVariantList ConfigBackend::problems() const
{
    return m_problems;
}

void ConfigBackend::classBegin()
{
}

void ConfigBackend::componentComplete()
{
    m_complete = true;
    load();
}

void ConfigBackend::addProblem(const QString &file, int line, const QString &key,
                               const QString &reason)
{
    m_problems.append(QVariantMap {
        { QStringLiteral("file"), file },
        { QStringLiteral("line"), line },
        { QStringLiteral("key"), key },
        { QStringLiteral("reason"), reason },
    });
}

QVariantMap ConfigBackend::overlay(const QVariantMap &defaults, const QVariantMap &user,
                                   const QHash<QString, int> &lines, const QString &path)
{
    QVariantMap result = defaults;

    for (auto entry = user.constBegin(); entry != user.constEnd(); ++entry) {
        const QString key = path.isEmpty() ? entry.key() : path + QLatin1Char('.') + entry.key();
        const int line = lines.value(key);

        if (!defaults.contains(entry.key())) {
            addProblem(m_userPath, line, key, QStringLiteral("unknown key"));
            continue;
        }

        QVariant reference = defaults.value(entry.key());

        if (!fits(entry.value(), reference)) {
            const QVariant alternative = m_alternatives.value(key);
            if (!alternative.isValid() || !fits(entry.value(), alternative)) {
                const QString expected = alternative.isValid()
                    ? nameOf(kindOf(reference)) + QStringLiteral(" or ") + nameOf(kindOf(alternative))
                    : nameOf(kindOf(reference));
                addProblem(m_userPath, line, key, QStringLiteral("expected %1").arg(expected));
                continue;
            }
            reference = alternative;
        }

        if (kindOf(reference) == Kind::Table) {
            result.insert(entry.key(), overlay(reference.toMap(), entry.value().toMap(), lines, key));
        } else if (kindOf(reference) == Kind::Number) {
            result.insert(entry.key(), entry.value().toDouble());
        } else {
            result.insert(entry.key(), entry.value());
        }
    }

    return result;
}

void ConfigBackend::load()
{
    if (!m_complete)
        return;

    watch();
    const QVariantList previousProblems = m_problems;
    m_problems.clear();

    QVariantMap defaults = m_defaults;
    QString text;
    if (!m_defaultsPath.isEmpty()) {
        if (!readText(m_defaultsPath, text)) {
            addProblem(m_defaultsPath, 0, QString(), QStringLiteral("cannot be read"));
        } else {
            const Toml::Document document = Toml::parse(text);
            if (!document.ok) {
                addProblem(m_defaultsPath, document.errorLine, QString(), document.reason);
            } else if (!document.value.isEmpty()) {
                defaults = document.value;
            } else if (m_defaults.isEmpty()) {
                addProblem(m_defaultsPath, 0, QString(), QStringLiteral("is empty"));
            }
            // Otherwise it is being saved: an editor empties the file first,
            // and the watch reads it again once it is written.
        }
    }

    QVariantMap values = defaults;
    if (!m_userPath.isEmpty() && QFileInfo::exists(m_userPath)) {
        if (!readText(m_userPath, text)) {
            addProblem(m_userPath, 0, QString(), QStringLiteral("cannot be read"));
        } else {
            const Toml::Document document = Toml::parse(text);
            if (document.ok)
                values = overlay(defaults, document.value, document.lines, QString());
            else
                addProblem(m_userPath, document.errorLine, QString(), document.reason);
        }
        const bool broken = std::any_of(m_problems.cbegin(), m_problems.cend(),
                                        [this](const QVariant &problem) {
                                            return problem.toMap().value(QStringLiteral("file"))
                                                       .toString() == m_userPath;
                                        });
        if (broken)
            values = m_values.isEmpty() ? defaults : m_values;
    }

    if (m_problems != previousProblems)
        emit problemsChanged();
    if (defaults != m_defaults) {
        m_defaults = defaults;
        emit defaultsChanged();
    }
    if (values != m_values) {
        m_values = values;
        emit valuesChanged();
    }
}

// An editor that saves by replacing the file drops it from the watch, so the
// nearest existing directory of each path is watched too, for the file coming
// back or appearing.
void ConfigBackend::watch()
{
    if (!m_watcher.files().isEmpty())
        m_watcher.removePaths(m_watcher.files());
    if (!m_watcher.directories().isEmpty())
        m_watcher.removePaths(m_watcher.directories());

    for (const QString &path : { m_defaultsPath, m_userPath }) {
        if (path.isEmpty())
            continue;
        if (QFileInfo::exists(path))
            m_watcher.addPath(path);
        QString directory = QFileInfo(path).absolutePath();
        while (!QFileInfo::exists(directory) && QFileInfo(directory).absolutePath() != directory)
            directory = QFileInfo(directory).absolutePath();
        m_watcher.addPath(directory);
    }
}
