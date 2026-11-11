#include "OsRelease.h"

#include <QFile>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>

class OsReleaseTest : public QObject {
    Q_OBJECT

private slots:
    void readsBareAndQuotedValues()
    {
        const QString text =
                QStringLiteral("# comment\nNAME=\"Some Linux\"\nID=some\nLOGO='some-logo'\n");
        QCOMPARE(OsRelease::field(text, QStringLiteral("NAME")), QStringLiteral("Some Linux"));
        QCOMPARE(OsRelease::field(text, QStringLiteral("ID")), QStringLiteral("some"));
        QCOMPARE(OsRelease::field(text, QStringLiteral("LOGO")), QStringLiteral("some-logo"));
        QCOMPARE(OsRelease::field(text, QStringLiteral("VERSION")), QString());
    }

    void readsTheFileAtItsPath()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath(QStringLiteral("os-release"));
        QFile file(path);
        QVERIFY(file.open(QIODevice::WriteOnly));
        file.write("NAME=\"Some Linux\"\nLOGO=some-logo\n");
        file.close();

        OsRelease release;
        QSignalSpy changed(&release, &OsRelease::changed);
        release.setPath(path);

        QCOMPARE(changed.count(), 1);
        QCOMPARE(release.name(), QStringLiteral("Some Linux"));
        QCOMPARE(release.logo(), QStringLiteral("some-logo"));
    }

    void givesNothingForAMissingFile()
    {
        OsRelease release;
        release.setPath(QStringLiteral("/nonexistent/os-release"));
        QCOMPARE(release.logo(), QString());
    }
};

QTEST_GUILESS_MAIN(OsReleaseTest)
#include "tst_OsRelease.moc"
