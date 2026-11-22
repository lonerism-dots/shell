#include "FilesBackend.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QTemporaryDir>
#include <QTest>

class FilesBackendTest : public QObject {
    Q_OBJECT

private:
    static bool writes(const QString &path, const QString &text = QString())
    {
        return FilesBackend().write(path, text).value(QStringLiteral("ok")).toBool();
    }

    static QString textAt(const QString &path)
    {
        return FilesBackend().read(path).value(QStringLiteral("text")).toString();
    }

private slots:
    void listsDirectoriesByNameWithoutFiles()
    {
        QTemporaryDir directory;
        QVERIFY(QDir(directory.path()).mkdir(QStringLiteral("b")));
        QVERIFY(QDir(directory.path()).mkdir(QStringLiteral("a")));
        QFile file(directory.filePath(QStringLiteral("c")));
        QVERIFY(file.open(QIODevice::WriteOnly));

        QCOMPARE(FilesBackend().directories(directory.path()),
                 QStringList({ QStringLiteral("a"), QStringLiteral("b") }));
    }

    void listsNothingInAMissingDirectory()
    {
        QCOMPARE(FilesBackend().directories(QStringLiteral("/nonexistent/directory")),
                 QStringList());
    }

    void listsFilesByNameWithoutDirectoriesOrHiddenFiles()
    {
        QTemporaryDir directory;
        QVERIFY(QDir(directory.path()).mkdir(QStringLiteral("c")));
        for (const QString &name :
             { QStringLiteral("b"), QStringLiteral("a"), QStringLiteral(".d") }) {
            QFile file(directory.filePath(name));
            QVERIFY(file.open(QIODevice::WriteOnly));
        }

        QCOMPARE(FilesBackend().files(directory.path()),
                 QStringList({ QStringLiteral("a"), QStringLiteral("b") }));
    }

    void listsNoFilesInAMissingDirectory()
    {
        QCOMPARE(FilesBackend().files(QStringLiteral("/nonexistent/directory")), QStringList());
    }

    void readsAFile()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("file"));
        QFile file(path);
        QVERIFY(file.open(QIODevice::WriteOnly));
        file.write("text \xc3\xa9");
        file.close();

        const QVariantMap read = FilesBackend().read(path);
        QCOMPARE(read.value(QStringLiteral("ok")).toBool(), true);
        QCOMPARE(read.value(QStringLiteral("missing")).toBool(), false);
        QCOMPARE(read.value(QStringLiteral("text")).toString(), QStringLiteral("text é"));
    }

    void tellsAMissingFile()
    {
        const QVariantMap read = FilesBackend().read(QStringLiteral("/nonexistent/file"));
        QCOMPARE(read.value(QStringLiteral("ok")).toBool(), false);
        QCOMPARE(read.value(QStringLiteral("missing")).toBool(), true);
        QVERIFY(!read.value(QStringLiteral("reason")).toString().isEmpty());
    }

    void tellsAFileThatCannotBeRead()
    {
        QTemporaryDir directory;
        const QVariantMap read = FilesBackend().read(directory.path());
        QCOMPARE(read.value(QStringLiteral("ok")).toBool(), false);
        QCOMPARE(read.value(QStringLiteral("missing")).toBool(), false);
        QVERIFY(!read.value(QStringLiteral("reason")).toString().isEmpty());
    }

    void writesAFileAndTheDirectoriesItNeeds()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("a/b/file"));

        QVERIFY(writes(path, QStringLiteral("text é")));
        QCOMPARE(textAt(path), QStringLiteral("text é"));
    }

    void replacesAFile()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("file"));
        QVERIFY(writes(path, QStringLiteral("old text")));

        QVERIFY(writes(path, QStringLiteral("new")));
        QCOMPARE(textAt(path), QStringLiteral("new"));
    }

    void tellsWhyAFileCannotBeWritten()
    {
        QTemporaryDir directory;
        const QString file = directory.filePath(QStringLiteral("file"));
        QVERIFY(writes(file));

        // A file stands where the directory of the path would be.
        const QVariantMap written =
                FilesBackend().write(file + QStringLiteral("/inside"), QString());
        QCOMPARE(written.value(QStringLiteral("ok")).toBool(), false);
        QVERIFY(!written.value(QStringLiteral("reason")).toString().isEmpty());
    }

    void removesAFile()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("file"));
        QVERIFY(writes(path));

        QVERIFY(FilesBackend().remove(path));
        QVERIFY(!QFile::exists(path));
    }

    void removesABrokenSymlink()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("link"));
        QVERIFY(QFile::link(directory.filePath(QStringLiteral("missing")), path));

        QVERIFY(FilesBackend().remove(path));
        QVERIFY(!QFileInfo(path).isSymLink());
    }

    void countsAMissingFileAsRemoved()
    {
        QVERIFY(FilesBackend().remove(QStringLiteral("/nonexistent/file")));
    }

    void neverRemovesADirectory()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("directory"));
        QVERIFY(QDir().mkdir(path));

        QVERIFY(!FilesBackend().remove(path));
        QVERIFY(QFileInfo(path).isDir());
    }

    void renamesADirectory()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("old"));
        const QString newPath = directory.filePath(QStringLiteral("new"));
        QVERIFY(writes(path + QStringLiteral("/file"), QStringLiteral("text")));

        QVERIFY(FilesBackend().rename(path, newPath));
        QCOMPARE(textAt(newPath + QStringLiteral("/file")), QStringLiteral("text"));
        QVERIFY(!QFileInfo::exists(path));
    }

    void renamesIntoDirectoriesItCreates()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("old"));
        const QString newPath = directory.filePath(QStringLiteral("a/b/new"));
        QVERIFY(writes(path + QStringLiteral("/file"), QStringLiteral("text")));

        QVERIFY(FilesBackend().rename(path, newPath));
        QCOMPARE(textAt(newPath + QStringLiteral("/file")), QStringLiteral("text"));
    }

    void renamesNothingOverAnExistingPath()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("old"));
        const QString newPath = directory.filePath(QStringLiteral("new"));
        QVERIFY(writes(path + QStringLiteral("/file")));
        QVERIFY(writes(newPath + QStringLiteral("/file"), QStringLiteral("kept")));

        QVERIFY(!FilesBackend().rename(path, newPath));
        QCOMPARE(textAt(newPath + QStringLiteral("/file")), QStringLiteral("kept"));
    }

    void removesADirectoryWithWhatItHolds()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("directory"));
        QVERIFY(writes(path + QStringLiteral("/inner/file")));

        QVERIFY(FilesBackend().removeDirectory(path));
        QVERIFY(!QFileInfo::exists(path));
    }

    void countsAMissingDirectoryAsRemoved()
    {
        QVERIFY(FilesBackend().removeDirectory(QStringLiteral("/nonexistent/directory")));
    }

    void neverRemovesASymlinkOrAFileAsADirectory()
    {
        QTemporaryDir directory;
        const QString real = directory.filePath(QStringLiteral("real"));
        const QString link = directory.filePath(QStringLiteral("link"));
        const QString file = directory.filePath(QStringLiteral("file"));
        QVERIFY(writes(real + QStringLiteral("/file")));
        QVERIFY(QFile::link(real, link));
        QVERIFY(writes(file));

        QVERIFY(!FilesBackend().removeDirectory(link));
        QVERIFY(!FilesBackend().removeDirectory(file));
        QVERIFY(QFileInfo::exists(real + QStringLiteral("/file")));
        QVERIFY(QFileInfo::exists(file));
    }

    void tellsAFileThroughASymlink()
    {
        QTemporaryDir directory;
        const QString file = directory.filePath(QStringLiteral("file"));
        const QString link = directory.filePath(QStringLiteral("link"));
        QVERIFY(writes(file));
        QVERIFY(QFile::link(file, link));

        QVERIFY(FilesBackend().isFile(file));
        QVERIFY(FilesBackend().isFile(link));
    }

    void tellsNoFileForADirectoryOrAMissingPath()
    {
        QTemporaryDir directory;

        QVERIFY(!FilesBackend().isFile(directory.path()));
        QVERIFY(!FilesBackend().isFile(QStringLiteral("/nonexistent/file")));
    }
};

QTEST_GUILESS_MAIN(FilesBackendTest)
#include "tst_FilesBackend.moc"
