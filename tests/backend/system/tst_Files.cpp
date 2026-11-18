#include "Files.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QTemporaryDir>
#include <QTest>

class FilesTest : public QObject {
    Q_OBJECT

private:
    static bool writes(const QString &path, const QString &text = QString())
    {
        return Files().write(path, text).value(QStringLiteral("ok")).toBool();
    }

    static QString textAt(const QString &path)
    {
        return Files().read(path).value(QStringLiteral("text")).toString();
    }

private slots:
    void listsDirectoriesByNameWithoutFiles()
    {
        QTemporaryDir directory;
        QVERIFY(QDir(directory.path()).mkdir(QStringLiteral("b")));
        QVERIFY(QDir(directory.path()).mkdir(QStringLiteral("a")));
        QFile file(directory.filePath(QStringLiteral("c")));
        QVERIFY(file.open(QIODevice::WriteOnly));

        QCOMPARE(Files().directories(directory.path()),
                 QStringList({ QStringLiteral("a"), QStringLiteral("b") }));
    }

    void listsNothingInAMissingDirectory()
    {
        QCOMPARE(Files().directories(QStringLiteral("/nonexistent/directory")), QStringList());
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

        QCOMPARE(Files().files(directory.path()),
                 QStringList({ QStringLiteral("a"), QStringLiteral("b") }));
    }

    void listsNoFilesInAMissingDirectory()
    {
        QCOMPARE(Files().files(QStringLiteral("/nonexistent/directory")), QStringList());
    }

    void readsAFile()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("file"));
        QFile file(path);
        QVERIFY(file.open(QIODevice::WriteOnly));
        file.write("text \xc3\xa9");
        file.close();

        const QVariantMap read = Files().read(path);
        QCOMPARE(read.value(QStringLiteral("ok")).toBool(), true);
        QCOMPARE(read.value(QStringLiteral("missing")).toBool(), false);
        QCOMPARE(read.value(QStringLiteral("text")).toString(), QStringLiteral("text é"));
    }

    void tellsAMissingFile()
    {
        const QVariantMap read = Files().read(QStringLiteral("/nonexistent/file"));
        QCOMPARE(read.value(QStringLiteral("ok")).toBool(), false);
        QCOMPARE(read.value(QStringLiteral("missing")).toBool(), true);
    }

    void tellsAFileThatCannotBeRead()
    {
        QTemporaryDir directory;
        const QVariantMap read = Files().read(directory.path());
        QCOMPARE(read.value(QStringLiteral("ok")).toBool(), false);
        QCOMPARE(read.value(QStringLiteral("missing")).toBool(), false);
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
        const QVariantMap written = Files().write(file + QStringLiteral("/inside"), QString());
        QCOMPARE(written.value(QStringLiteral("ok")).toBool(), false);
        QVERIFY(!written.value(QStringLiteral("reason")).toString().isEmpty());
    }

    void removesAFile()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("file"));
        QVERIFY(writes(path));

        QVERIFY(Files().remove(path));
        QVERIFY(!QFile::exists(path));
    }

    void removesABrokenSymlink()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("link"));
        QVERIFY(QFile::link(directory.filePath(QStringLiteral("missing")), path));

        QVERIFY(Files().remove(path));
        QVERIFY(!QFileInfo(path).isSymLink());
    }

    void countsAMissingFileAsRemoved()
    {
        QVERIFY(Files().remove(QStringLiteral("/nonexistent/file")));
    }

    void neverRemovesADirectory()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("directory"));
        QVERIFY(QDir().mkdir(path));

        QVERIFY(!Files().remove(path));
        QVERIFY(QFileInfo(path).isDir());
    }

    void renamesADirectory()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("old"));
        const QString newPath = directory.filePath(QStringLiteral("new"));
        QVERIFY(writes(path + QStringLiteral("/file"), QStringLiteral("text")));

        QVERIFY(Files().rename(path, newPath));
        QCOMPARE(textAt(newPath + QStringLiteral("/file")), QStringLiteral("text"));
        QVERIFY(!QFileInfo::exists(path));
    }

    void renamesIntoDirectoriesItCreates()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("old"));
        const QString newPath = directory.filePath(QStringLiteral("a/b/new"));
        QVERIFY(writes(path + QStringLiteral("/file"), QStringLiteral("text")));

        QVERIFY(Files().rename(path, newPath));
        QCOMPARE(textAt(newPath + QStringLiteral("/file")), QStringLiteral("text"));
    }

    void renamesNothingOverAnExistingPath()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("old"));
        const QString newPath = directory.filePath(QStringLiteral("new"));
        QVERIFY(writes(path + QStringLiteral("/file")));
        QVERIFY(writes(newPath + QStringLiteral("/file"), QStringLiteral("kept")));

        QVERIFY(!Files().rename(path, newPath));
        QCOMPARE(textAt(newPath + QStringLiteral("/file")), QStringLiteral("kept"));
    }

    void removesADirectoryWithWhatItHolds()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("directory"));
        QVERIFY(writes(path + QStringLiteral("/inner/file")));

        QVERIFY(Files().removeDirectory(path));
        QVERIFY(!QFileInfo::exists(path));
    }

    void countsAMissingDirectoryAsRemoved()
    {
        QVERIFY(Files().removeDirectory(QStringLiteral("/nonexistent/directory")));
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

        QVERIFY(!Files().removeDirectory(link));
        QVERIFY(!Files().removeDirectory(file));
        QVERIFY(QFileInfo::exists(real + QStringLiteral("/file")));
        QVERIFY(QFileInfo::exists(file));
    }
};

QTEST_GUILESS_MAIN(FilesTest)
#include "tst_Files.moc"
