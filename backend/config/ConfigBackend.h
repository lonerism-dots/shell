#pragma once

#include <QFileSystemWatcher>
#include <QObject>
#include <QQmlParserStatus>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqml.h>

// The defaults file with the person's file laid over it. The defaults are the
// schema: a key the person writes must exist there and have its type, or the
// kind `alternatives` gives it. A key that fails keeps its last good value,
// and a file that does not parse keeps every last good value. The person's
// file is never written.
class ConfigBackend : public QObject, public QQmlParserStatus {
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    QML_ELEMENT

    Q_PROPERTY(QString defaultsPath READ defaultsPath WRITE setDefaultsPath NOTIFY defaultsPathChanged)
    Q_PROPERTY(QString userPath READ userPath WRITE setUserPath NOTIFY userPathChanged)
    Q_PROPERTY(QVariantMap values READ values NOTIFY valuesChanged)
    // The defaults file alone.
    Q_PROPERTY(QVariantMap defaults READ defaults NOTIFY defaultsChanged)
    // A second kind some keys accept, by dotted key: a value of that kind,
    // such as 0.0 for a number.
    Q_PROPERTY(QVariantMap alternatives READ alternatives WRITE setAlternatives NOTIFY alternativesChanged)
    // Each one { file, line, key, reason }; line is 0 when there is none.
    Q_PROPERTY(QVariantList problems READ problems NOTIFY problemsChanged)

public:
    explicit ConfigBackend(QObject *parent = nullptr);

    QString defaultsPath() const;
    void setDefaultsPath(const QString &path);
    QString userPath() const;
    void setUserPath(const QString &path);
    QVariantMap alternatives() const;
    void setAlternatives(const QVariantMap &alternatives);
    QVariantMap values() const;
    QVariantMap defaults() const;
    QVariantList problems() const;

    void classBegin() override;
    void componentComplete() override;

signals:
    void defaultsPathChanged();
    void userPathChanged();
    void alternativesChanged();
    void valuesChanged();
    void defaultsChanged();
    void problemsChanged();

private:
    void load();
    void watch();
    void addProblem(const QString &file, int line, const QString &key, const QString &reason);
    QVariantMap overlay(const QVariantMap &defaults, const QVariantMap &user,
                        const QVariantMap &lastGood, const QHash<QString, int> &lines,
                        const QString &path);

    QString m_defaultsPath;
    QString m_userPath;
    QVariantMap m_alternatives;
    QVariantMap m_values;
    QVariantMap m_defaults;
    QVariantList m_problems;
    bool m_complete = false;
    QFileSystemWatcher m_watcher;
};
