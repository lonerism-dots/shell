#pragma once

#include <QByteArray>
#include <QDateTime>
#include <QFileSystemWatcher>
#include <QHash>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QTimer>
#include <QtQmlIntegration>

// Tells when files or directories at `paths` have changed: written, replaced,
// removed or appearing, also when their directory does not exist yet. A
// directory changes when an entry directly in it is added or removed.
class FileWatcher : public QObject {
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QStringList paths READ paths WRITE setPaths NOTIFY pathsChanged)
    // Compares the content of files instead of their size and time. Reads every
    // file on the thread that draws at each change, so it is for small files.
    Q_PROPERTY(bool compareContent READ compareContent WRITE setCompareContent NOTIFY
                       compareContentChanged)

public:
    explicit FileWatcher(QObject *parent = nullptr);

    QStringList paths() const;
    void setPaths(const QStringList &paths);
    bool compareContent() const;
    void setCompareContent(bool compareContent);

signals:
    void pathsChanged();
    void compareContentChanged();
    // Once the watched places have been quiet for a moment, so a save in
    // several steps counts as one, with every path whose state differs.
    void changed(const QStringList &changedPaths);

private:
    struct State {
        bool exists = false;
        qint64 size = 0;
        QDateTime modified;
        QByteArray content;

        bool operator==(const State &other) const = default;
    };

    State stateOf(const QString &path) const;
    void remember();
    void watch();
    void compare();

    QStringList m_paths;
    bool m_compareContent = false;
    QHash<QString, State> m_states;
    QFileSystemWatcher m_watcher;
    QTimer m_quiet;
};
