#include "FileWatcher.h"

#include <QCryptographicHash>
#include <QFile>
#include <QFileInfo>

namespace {

// Events this close together count as one change.
constexpr int quietMilliseconds = 50;

} // namespace

FileWatcher::FileWatcher(QObject *parent) : QObject(parent)
{
    m_quiet.setSingleShot(true);
    m_quiet.setInterval(quietMilliseconds);
    connect(&m_quiet, &QTimer::timeout, this, &FileWatcher::compare);

    const auto restart = [this] { m_quiet.start(); };
    connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, restart);
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, restart);
}

QStringList FileWatcher::paths() const
{
    return m_paths;
}

void FileWatcher::setPaths(const QStringList &paths)
{
    if (paths == m_paths)
        return;
    m_paths = paths;
    emit pathsChanged();
    watch();
    remember();
}

bool FileWatcher::compareContent() const
{
    return m_compareContent;
}

void FileWatcher::setCompareContent(bool compareContent)
{
    if (compareContent == m_compareContent)
        return;
    m_compareContent = compareContent;
    emit compareContentChanged();
    remember();
}

FileWatcher::State FileWatcher::stateOf(const QString &path) const
{
    const QFileInfo info(path);
    State state;
    state.exists = info.exists();
    if (!state.exists)
        return state;
    if (m_compareContent && info.isFile()) {
        QFile file(path);
        QCryptographicHash hash(QCryptographicHash::Sha1);
        if (file.open(QIODevice::ReadOnly) && hash.addData(&file))
            state.content = hash.result();
        return state;
    }
    state.size = info.isFile() ? info.size() : 0;
    state.modified = info.lastModified();
    return state;
}

void FileWatcher::remember()
{
    m_states.clear();
    for (const QString &path : std::as_const(m_paths))
        m_states.insert(path, stateOf(path));
}

// An editor that saves by replacing a file drops it from the watch, so the
// nearest existing directory of each path is watched too, for the file coming
// back or appearing.
void FileWatcher::watch()
{
    if (!m_watcher.files().isEmpty())
        m_watcher.removePaths(m_watcher.files());
    if (!m_watcher.directories().isEmpty())
        m_watcher.removePaths(m_watcher.directories());

    QStringList places;
    for (const QString &path : std::as_const(m_paths)) {
        if (QFileInfo::exists(path))
            places.append(path);
        QString directory = QFileInfo(path).absolutePath();
        while (!QFileInfo::exists(directory) && QFileInfo(directory).absolutePath() != directory)
            directory = QFileInfo(directory).absolutePath();
        places.append(directory);
    }
    places.removeDuplicates();
    if (!places.isEmpty())
        m_watcher.addPaths(places);
}

// The watch is set first, so that what appears while it is set shows in the
// comparison.
void FileWatcher::compare()
{
    watch();

    QStringList changedPaths;
    for (const QString &path : std::as_const(m_paths)) {
        const State state = stateOf(path);
        if (state == m_states.value(path))
            continue;
        m_states.insert(path, state);
        changedPaths.append(path);
    }
    if (!changedPaths.isEmpty())
        emit changed(changedPaths);
}
