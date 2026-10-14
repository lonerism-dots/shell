#include "ThemeBackend.h"

#include "Toml.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>

namespace {

const QString manifestName = QStringLiteral("manifest.json");
const QString colorsName = QStringLiteral("colors.toml");

bool readBytes(const QString &path, QByteArray &bytes)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly))
        return false;
    bytes = file.readAll();
    return true;
}

// The manifest's fields, or an empty name when it is not a valid manifest.
QVariantMap readManifest(const QString &path, QString &reason)
{
    QByteArray bytes;
    if (!readBytes(path, bytes)) {
        reason = QStringLiteral("cannot be read");
        return {};
    }

    QJsonParseError error;
    const QJsonDocument document = QJsonDocument::fromJson(bytes, &error);
    if (!document.isObject()) {
        reason = error.error == QJsonParseError::NoError ? QStringLiteral("is not an object")
                                                         : error.errorString();
        return {};
    }

    const QJsonObject object = document.object();
    const QString name = object.value(QStringLiteral("name")).toString();
    const QString version = object.value(QStringLiteral("version")).toString();
    const QString scheme = object.value(QStringLiteral("scheme")).toString();
    if (name.isEmpty())
        reason = QStringLiteral("needs a name");
    else if (version.isEmpty())
        reason = QStringLiteral("needs a version");
    else if (scheme != QLatin1String("light") && scheme != QLatin1String("dark"))
        reason = QStringLiteral("needs a scheme, light or dark");
    if (!reason.isEmpty())
        return {};

    return {
        { QStringLiteral("name"), name },
        { QStringLiteral("version"), version },
        { QStringLiteral("scheme"), scheme },
    };
}

}

ThemeBackend::ThemeBackend(QObject *parent)
    : QObject(parent)
{
    connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, &ThemeBackend::load);
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, &ThemeBackend::load);
}

QStringList ThemeBackend::directories() const
{
    return m_directories;
}

void ThemeBackend::setDirectories(const QStringList &directories)
{
    if (directories == m_directories)
        return;
    m_directories = directories;
    emit directoriesChanged();
    load();
}

QString ThemeBackend::name() const
{
    return m_name;
}

void ThemeBackend::setName(const QString &name)
{
    if (name == m_name)
        return;
    m_name = name;
    emit nameChanged();
    load();
}

QString ThemeBackend::fallbackName() const
{
    return m_fallbackName;
}

void ThemeBackend::setFallbackName(const QString &name)
{
    if (name == m_fallbackName)
        return;
    m_fallbackName = name;
    emit fallbackNameChanged();
    load();
}

QStringList ThemeBackend::requiredRoles() const
{
    return m_requiredRoles;
}

void ThemeBackend::setRequiredRoles(const QStringList &roles)
{
    if (roles == m_requiredRoles)
        return;
    m_requiredRoles = roles;
    emit requiredRolesChanged();
    load();
}

QVariantList ThemeBackend::themes() const
{
    return m_themes;
}

QString ThemeBackend::current() const
{
    return m_current;
}

QString ThemeBackend::scheme() const
{
    return m_scheme;
}

QVariantMap ThemeBackend::colors() const
{
    return m_colors;
}

QVariantList ThemeBackend::problems() const
{
    return m_problems;
}

void ThemeBackend::classBegin()
{
}

void ThemeBackend::componentComplete()
{
    m_complete = true;
    load();
}

void ThemeBackend::addProblem(const QString &file, int line, const QString &key,
                              const QString &reason)
{
    m_problems.append(QVariantMap {
        { QStringLiteral("file"), file },
        { QStringLiteral("line"), line },
        { QStringLiteral("key"), key },
        { QStringLiteral("reason"), reason },
    });
}

// #TODO: Warn when a role and its on-role, such as primary and onPrimary,
// contrast less than 4.5:1.
bool ThemeBackend::read(const QString &id, Loaded &loaded)
{
    const QString directory = m_paths.value(id);
    if (directory.isEmpty()) {
        addProblem(QString(), 0, QString(), QStringLiteral("no theme named %1").arg(id));
        return false;
    }

    const QString manifestPath = QDir(directory).filePath(manifestName);
    QString reason;
    const QVariantMap manifest = readManifest(manifestPath, reason);
    if (manifest.isEmpty()) {
        addProblem(manifestPath, 0, QString(), reason);
        return false;
    }

    const QString colorsPath = QDir(directory).filePath(colorsName);
    QByteArray bytes;
    if (!readBytes(colorsPath, bytes)) {
        addProblem(colorsPath, 0, QString(), QStringLiteral("cannot be read"));
        return false;
    }
    const Toml::Document document = Toml::parse(QString::fromUtf8(bytes));
    if (!document.ok) {
        addProblem(colorsPath, document.errorLine, QString(), document.reason);
        return false;
    }

    static const QRegularExpression tonePattern(QStringLiteral("^#[0-9a-fA-F]{6}$"));
    bool valid = true;

    const QVariantMap palette = document.value.value(QStringLiteral("palette")).toMap();
    for (auto tone = palette.constBegin(); tone != palette.constEnd(); ++tone) {
        if (tone.value().typeId() != QMetaType::QString
            || !tonePattern.match(tone.value().toString()).hasMatch()) {
            const QString key = QStringLiteral("palette.") + tone.key();
            addProblem(colorsPath, document.lines.value(key), key,
                       QStringLiteral("expected a tone as #rrggbb"));
            valid = false;
        }
    }

    const QVariantMap roles = document.value.value(QStringLiteral("roles")).toMap();
    QVariantMap colors;
    for (const QString &role : m_requiredRoles) {
        const QString key = QStringLiteral("roles.") + role;
        if (!roles.contains(role)) {
            addProblem(colorsPath, 0, key, QStringLiteral("missing"));
            valid = false;
            continue;
        }
        const QVariant value = roles.value(role);
        const int line = document.lines.value(key);
        QString tone;
        double alpha = 1;
        if (value.typeId() == QMetaType::QVariantMap) {
            const QVariantMap entry = value.toMap();
            tone = entry.value(QStringLiteral("tone")).toString();
            const QVariant given = entry.value(QStringLiteral("alpha"));
            const bool number = given.typeId() == QMetaType::Double
                || given.typeId() == QMetaType::LongLong;
            if (!number || given.toDouble() < 0 || given.toDouble() > 1) {
                addProblem(colorsPath, line, key, QStringLiteral("expected an alpha from 0 to 1"));
                valid = false;
                continue;
            }
            alpha = given.toDouble();
        } else {
            tone = value.toString();
        }
        if (!palette.contains(tone)) {
            addProblem(colorsPath, line, key,
                       QStringLiteral("no tone named %1 in the palette").arg(tone));
            valid = false;
            continue;
        }
        // #aarrggbb, as Qt reads a color with an alpha.
        const QString rgb = palette.value(tone).toString().toLower().mid(1);
        const QString argb = alpha < 1
            ? QStringLiteral("%1").arg(qRound(alpha * 255), 2, 16, QLatin1Char('0')) + rgb
            : rgb;
        colors.insert(role, QLatin1Char('#') + argb);
    }

    for (auto role = roles.constBegin(); role != roles.constEnd(); ++role) {
        if (!m_requiredRoles.contains(role.key())) {
            const QString key = QStringLiteral("roles.") + role.key();
            addProblem(colorsPath, document.lines.value(key), key, QStringLiteral("unknown role"));
        }
    }

    if (!valid)
        return false;

    loaded.scheme = manifest.value(QStringLiteral("scheme")).toString();
    loaded.colors = colors;
    return true;
}

void ThemeBackend::load()
{
    if (!m_complete)
        return;

    const QVariantList previousProblems = m_problems;
    m_problems.clear();

    m_paths.clear();
    QVariantList themes;
    for (const QString &root : m_directories) {
        const QFileInfoList entries = QDir(root).entryInfoList(QDir::Dirs | QDir::NoDotAndDotDot,
                                                                QDir::Name);
        for (const QFileInfo &entry : entries) {
            const QString id = entry.fileName();
            if (m_paths.contains(id))
                continue;
            const QString manifestPath = QDir(entry.filePath()).filePath(manifestName);
            if (!QFileInfo::exists(manifestPath))
                continue;
            m_paths.insert(id, entry.filePath());
            QString reason;
            QVariantMap manifest = readManifest(manifestPath, reason);
            if (manifest.isEmpty()) {
                addProblem(manifestPath, 0, QString(), reason);
                continue;
            }
            manifest.insert(QStringLiteral("id"), id);
            themes.append(manifest);
        }
    }
    if (themes != m_themes) {
        m_themes = themes;
        emit themesChanged();
    }

    watch();

    Loaded loaded;
    QString applied;
    if (!m_name.isEmpty() && read(m_name, loaded))
        applied = m_name;
    else if (m_current.isEmpty() && !m_fallbackName.isEmpty() && m_fallbackName != m_name
             && read(m_fallbackName, loaded))
        applied = m_fallbackName;

    if (m_problems != previousProblems)
        emit problemsChanged();

    if (!applied.isEmpty()
        && (applied != m_current || loaded.scheme != m_scheme || loaded.colors != m_colors)) {
        m_current = applied;
        m_scheme = loaded.scheme;
        m_colors = loaded.colors;
        emit currentChanged();
    }
}

// The nearest existing directory of each theme root, every theme directory and
// the files of the themes asked for, so a theme added, removed or edited takes
// effect at once.
void ThemeBackend::watch()
{
    if (!m_watcher.files().isEmpty())
        m_watcher.removePaths(m_watcher.files());
    if (!m_watcher.directories().isEmpty())
        m_watcher.removePaths(m_watcher.directories());

    QStringList paths;
    for (const QString &root : m_directories) {
        QString directory = QFileInfo(root).absoluteFilePath();
        while (!QFileInfo::exists(directory) && QFileInfo(directory).absolutePath() != directory)
            directory = QFileInfo(directory).absolutePath();
        paths.append(directory);
    }
    for (const QString &directory : std::as_const(m_paths))
        paths.append(directory);
    for (const QString &id : { m_name, m_fallbackName }) {
        const QString directory = m_paths.value(id);
        if (directory.isEmpty())
            continue;
        for (const QString &file : { manifestName, colorsName }) {
            const QString path = QDir(directory).filePath(file);
            if (QFileInfo::exists(path))
                paths.append(path);
        }
    }
    if (!paths.isEmpty())
        m_watcher.addPaths(paths);
}
