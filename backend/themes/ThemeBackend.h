#pragma once

#include <QFileSystemWatcher>
#include <QObject>
#include <QQmlParserStatus>
#include <QString>
#include <QStringList>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqml.h>

// Themes are directories holding manifest.json and colors.toml; a theme's id
// is its directory's name, and an earlier directory in `directories` hides a
// theme of the same id in a later one. The theme `name` is applied when it is
// valid; otherwise the last applied theme stays, or `fallbackName` is applied
// when none is.
class ThemeBackend : public QObject, public QQmlParserStatus {
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    QML_ELEMENT

    Q_PROPERTY(QStringList directories READ directories WRITE setDirectories NOTIFY directoriesChanged)
    Q_PROPERTY(QString name READ name WRITE setName NOTIFY nameChanged)
    Q_PROPERTY(QString fallbackName READ fallbackName WRITE setFallbackName NOTIFY fallbackNameChanged)
    // The roles every theme gives a tone.
    Q_PROPERTY(QStringList requiredRoles READ requiredRoles WRITE setRequiredRoles NOTIFY requiredRolesChanged)
    // Each one { id, name, version, scheme }.
    Q_PROPERTY(QVariantList themes READ themes NOTIFY themesChanged)
    // The id of the theme in force; empty while none is.
    Q_PROPERTY(QString current READ current NOTIFY currentChanged)
    // "light" or "dark".
    Q_PROPERTY(QString scheme READ scheme NOTIFY currentChanged)
    // Each role's tone as "#rrggbb".
    Q_PROPERTY(QVariantMap colors READ colors NOTIFY currentChanged)
    // Each one { file, line, key, reason }; line is 0 when there is none.
    Q_PROPERTY(QVariantList problems READ problems NOTIFY problemsChanged)

public:
    explicit ThemeBackend(QObject *parent = nullptr);

    QStringList directories() const;
    void setDirectories(const QStringList &directories);
    QString name() const;
    void setName(const QString &name);
    QString fallbackName() const;
    void setFallbackName(const QString &name);
    QStringList requiredRoles() const;
    void setRequiredRoles(const QStringList &roles);
    QVariantList themes() const;
    QString current() const;
    QString scheme() const;
    QVariantMap colors() const;
    QVariantList problems() const;

    void classBegin() override;
    void componentComplete() override;

signals:
    void directoriesChanged();
    void nameChanged();
    void fallbackNameChanged();
    void requiredRolesChanged();
    void themesChanged();
    void currentChanged();
    void problemsChanged();

private:
    struct Loaded {
        QString scheme;
        QVariantMap colors;
    };

    void load();
    void watch();
    bool read(const QString &id, Loaded &loaded);
    void addProblem(const QString &file, int line, const QString &key, const QString &reason);

    QStringList m_directories;
    QString m_name;
    QString m_fallbackName;
    QStringList m_requiredRoles;
    QVariantList m_themes;
    // Each theme's directory, by id.
    QHash<QString, QString> m_paths;
    QString m_current;
    QString m_scheme;
    QVariantMap m_colors;
    QVariantList m_problems;
    bool m_complete = false;
    QFileSystemWatcher m_watcher;
};
