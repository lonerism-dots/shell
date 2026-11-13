#pragma once

#include <QObject>
#include <QString>
#include <QtQmlIntegration>

// The fields of an os-release file at `path`, as the file reads at the time
// the path is set.
class OsRelease : public QObject {
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QString path READ path WRITE setPath NOTIFY changed)
    // Such as "Arch Linux".
    Q_PROPERTY(QString name READ name NOTIFY changed)
    // The icon name of the system's logo, such as "archlinux-logo"; empty
    // when the file gives none.
    Q_PROPERTY(QString logo READ logo NOTIFY changed)

public:
    explicit OsRelease(QObject *parent = nullptr);

    QString path() const;
    void setPath(const QString &path);
    QString name() const;
    QString logo() const;

    // The value of `key` in os-release text, unquoted; empty without one.
    static QString field(const QString &text, const QString &key);

signals:
    void changed();

private:
    QString m_path;
    QString m_name;
    QString m_logo;
};
