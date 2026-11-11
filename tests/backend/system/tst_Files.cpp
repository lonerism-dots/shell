#include "Files.h"

#include <QDir>
#include <QFile>
#include <QTemporaryDir>
#include <QTest>

class FilesTest : public QObject {
    Q_OBJECT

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
};

QTEST_GUILESS_MAIN(FilesTest)
#include "tst_Files.moc"
