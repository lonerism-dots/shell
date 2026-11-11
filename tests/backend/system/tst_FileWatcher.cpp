#include "FileWatcher.h"

#include <QDir>
#include <QFile>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>

namespace {

// Longer than the watcher's quiet moment.
constexpr int settledMilliseconds = 200;

void write(const QString &path, const QByteArray &text)
{
    QFile file(path);
    QVERIFY(file.open(QIODevice::WriteOnly | QIODevice::Truncate));
    file.write(text);
}

} // namespace

class FileWatcherTest : public QObject {
    Q_OBJECT

private slots:
    void tellsOfAWriteWithItsPath()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("file"));
        write(path, "one");

        FileWatcher watcher;
        watcher.setPaths({ path });
        QSignalSpy changed(&watcher, &FileWatcher::changed);

        write(path, "two!");
        QVERIFY(changed.wait());
        QCOMPARE(changed.first().first().toStringList(), QStringList{ path });
    }

    void followsAFileThatIsReplaced()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("file"));
        const QString next = directory.filePath(QStringLiteral("next"));
        write(path, "one");

        FileWatcher watcher;
        watcher.setPaths({ path });
        QSignalSpy changed(&watcher, &FileWatcher::changed);

        write(next, "two!");
        QVERIFY(QFile::remove(path));
        QVERIFY(QFile::rename(next, path));
        QVERIFY(changed.wait());
        QTest::qWait(settledMilliseconds);
        QCOMPARE(changed.count(), 1);

        write(path, "three");
        QVERIFY(changed.wait());
    }

    void countsASaveInStepsAsOne()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("file"));
        const QString backup = path + QLatin1Char('~');
        write(path, "one");

        FileWatcher watcher;
        watcher.setPaths({ path });
        QSignalSpy changed(&watcher, &FileWatcher::changed);

        QVERIFY(QFile::rename(path, backup));
        write(path, "two!");
        QVERIFY(QFile::remove(backup));
        QVERIFY(changed.wait());
        QTest::qWait(settledMilliseconds);
        QCOMPARE(changed.count(), 1);
    }

    void ignoresAnotherEntryOfTheDirectory()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("file"));
        write(path, "one");

        FileWatcher watcher;
        watcher.setPaths({ path });
        QSignalSpy changed(&watcher, &FileWatcher::changed);

        write(directory.filePath(QStringLiteral(".file.swp")), "swap");
        QTest::qWait(settledMilliseconds);
        QCOMPARE(changed.count(), 0);
    }

    void seesAFileAppearInADirectoryThatDidNotExist()
    {
        QTemporaryDir directory;
        const QString inner = directory.filePath(QStringLiteral("deep/inner"));
        const QString path = inner + QStringLiteral("/file");

        FileWatcher watcher;
        watcher.setPaths({ path });
        QSignalSpy changed(&watcher, &FileWatcher::changed);

        QVERIFY(QDir().mkpath(inner));
        QTest::qWait(settledMilliseconds);
        QCOMPARE(changed.count(), 0);

        write(path, "one");
        QVERIFY(changed.wait());
    }

    void tellsOfARemoval()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("file"));
        write(path, "one");

        FileWatcher watcher;
        watcher.setPaths({ path });
        QSignalSpy changed(&watcher, &FileWatcher::changed);

        QVERIFY(QFile::remove(path));
        QVERIFY(changed.wait());
    }

    void tellsOfAnEntryAddedToAWatchedDirectory()
    {
        QTemporaryDir root;
        const QString watched = root.filePath(QStringLiteral("watched"));
        QVERIFY(QDir().mkpath(watched));
        QTest::qWait(settledMilliseconds);

        FileWatcher watcher;
        watcher.setPaths({ watched });
        QSignalSpy changed(&watcher, &FileWatcher::changed);

        write(watched + QStringLiteral("/entry"), "one");
        QVERIFY(changed.wait());
        QCOMPARE(changed.first().first().toStringList(), QStringList{ watched });
    }

    void givesEveryChangedPathAtOnce()
    {
        QTemporaryDir directory;
        const QString first = directory.filePath(QStringLiteral("first"));
        const QString second = directory.filePath(QStringLiteral("second"));
        const QString third = directory.filePath(QStringLiteral("third"));
        write(first, "one");
        write(second, "one");
        write(third, "one");

        FileWatcher watcher;
        watcher.setPaths({ first, second, third });
        QSignalSpy changed(&watcher, &FileWatcher::changed);

        write(first, "two!");
        write(second, "two!");
        QVERIFY(changed.wait());
        QTest::qWait(settledMilliseconds);
        QCOMPARE(changed.count(), 1);
        QCOMPARE(changed.first().first().toStringList(), QStringList({ first, second }));
    }

    void missesContentOfTheSameSizeAndTimeUnlessAskedToCompareIt()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("file"));
        write(path, "abc");
        QFile file(path);
        QVERIFY(file.open(QIODevice::ReadWrite));
        const QDateTime time = file.fileTime(QFileDevice::FileModificationTime);

        const auto swapLetters = [&](const QByteArray &text) {
            QVERIFY(file.seek(0));
            file.write(text);
            file.flush();
            QVERIFY(file.setFileTime(time, QFileDevice::FileModificationTime));
        };

        FileWatcher byState;
        byState.setPaths({ path });
        QSignalSpy changedByState(&byState, &FileWatcher::changed);
        FileWatcher byContent;
        byContent.setCompareContent(true);
        byContent.setPaths({ path });
        QSignalSpy changedByContent(&byContent, &FileWatcher::changed);

        swapLetters("bac");
        QVERIFY(changedByContent.wait());
        QTest::qWait(settledMilliseconds);
        QCOMPARE(changedByState.count(), 0);
    }

    void comparingContentIgnoresATouch()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("file"));
        write(path, "one");

        FileWatcher watcher;
        watcher.setCompareContent(true);
        watcher.setPaths({ path });
        QSignalSpy changed(&watcher, &FileWatcher::changed);

        write(path, "one");
        QTest::qWait(settledMilliseconds);
        QCOMPARE(changed.count(), 0);
    }

    void watchesNothingWithoutPaths()
    {
        FileWatcher watcher;
        watcher.setPaths({ QStringLiteral("/nonexistent/file") });
        watcher.setPaths({ });
        QCOMPARE(watcher.paths(), QStringList());
    }
};

QTEST_GUILESS_MAIN(FileWatcherTest)
#include "tst_FileWatcher.moc"
