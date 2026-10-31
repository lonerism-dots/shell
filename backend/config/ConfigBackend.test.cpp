#include "ConfigBackend.h"

#include <QDir>
#include <QFile>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>

namespace {

void write(const QString &path, const QByteArray &text)
{
    QDir().mkpath(QFileInfo(path).absolutePath());
    QFile file(path);
    QVERIFY(file.open(QIODevice::WriteOnly | QIODevice::Truncate));
    file.write(text);
}

QVariant at(const QVariantMap &values, const QString &path)
{
    QVariant value = values;
    for (const QString &key : path.split(QLatin1Char('.')))
        value = value.toMap().value(key);
    return value;
}

const QByteArray defaults = "[theme]\nname = \"flexoki-dark\"\n\n[bar]\nheight = 32\nopacity = 0.9\n";

}

class ConfigBackendTest : public QObject {
    Q_OBJECT

private slots:
    void init()
    {
        QVERIFY(m_dir.isValid());
        m_defaults = m_dir.filePath(QStringLiteral("default/config.toml"));
        // A home of its own per test, where the person's directory is missing
        // until a test writes the file.
        m_user = m_dir.filePath(QStringLiteral("%1/lonerism/config.toml")
                                    .arg(QLatin1String(QTest::currentTestFunction())));
        write(m_defaults, defaults);
    }

    void givesTheDefaultsWithoutAUserFile()
    {
        ConfigBackend config;
        start(config);

        QCOMPARE(at(config.values(), QStringLiteral("theme.name")).toString(), QStringLiteral("flexoki-dark"));
        QVERIFY(config.problems().isEmpty());
    }

    void laysTheUserFileOver()
    {
        write(m_user, "[bar]\nheight = 40\nopacity = 1\n");
        ConfigBackend config;
        start(config);

        QCOMPARE(at(config.values(), QStringLiteral("bar.height")).toLongLong(), 40);
        QCOMPARE(at(config.defaults(), QStringLiteral("bar.height")).toLongLong(), 32);
        QCOMPARE(at(config.values(), QStringLiteral("bar.opacity")).typeId(), QMetaType::Double);
        QCOMPARE(at(config.values(), QStringLiteral("theme.name")).toString(), QStringLiteral("flexoki-dark"));
        QVERIFY(config.problems().isEmpty());
    }

    void reportsAnUnknownKeyAndStartsOnTheDefaults()
    {
        write(m_user, "[bar]\nheigth = 40\nheight = 48\n");
        ConfigBackend config;
        start(config);

        QCOMPARE(config.problems().size(), 1);
        const QVariantMap problem = config.problems().first().toMap();
        QCOMPARE(problem.value(QStringLiteral("key")).toString(), QStringLiteral("bar.heigth"));
        QCOMPARE(problem.value(QStringLiteral("line")).toInt(), 2);
        QCOMPARE(at(config.values(), QStringLiteral("bar.height")).toLongLong(), 32);
    }

    void keepsTheLastGoodFileOnAWrongType()
    {
        write(m_user, "[bar]\nheight = 40\n");
        ConfigBackend config;
        start(config);
        QSignalSpy problems(&config, &ConfigBackend::problemsChanged);

        write(m_user, "[bar]\nheight = \"tall\"\nopacity = 0.5\n");
        QTRY_VERIFY(problems.count() > 0);

        QCOMPARE(at(config.values(), QStringLiteral("bar.height")).toLongLong(), 40);
        QCOMPARE(at(config.values(), QStringLiteral("bar.opacity")).toDouble(), 0.9);
        QCOMPARE(config.problems().first().toMap().value(QStringLiteral("key")).toString(),
                 QStringLiteral("bar.height"));
    }

    void acceptsTheSecondKindOfAKey()
    {
        write(m_defaults, defaults + "mode = \"auto\"\n");
        write(m_user, "[bar]\nmode = 1\n");
        ConfigBackend config;
        config.setAlternatives({ { QStringLiteral("bar.mode"), 0.0 } });
        start(config);

        QCOMPARE(at(config.values(), QStringLiteral("bar.mode")).typeId(), QMetaType::Double);
        QVERIFY(config.problems().isEmpty());
    }

    void rejectsAKindNeitherKeyTakes()
    {
        write(m_defaults, defaults + "mode = \"auto\"\n");
        write(m_user, "[bar]\nmode = true\n");
        ConfigBackend config;
        config.setAlternatives({ { QStringLiteral("bar.mode"), 0.0 } });
        start(config);

        QCOMPARE(at(config.values(), QStringLiteral("bar.mode")).toString(), QStringLiteral("auto"));
        QCOMPARE(config.problems().first().toMap().value(QStringLiteral("reason")).toString(),
                 QStringLiteral("expected text or a number"));
    }

    void keepsEveryLastGoodValueWhenTheFileBreaks()
    {
        write(m_user, "[bar]\nheight = 40\n");
        ConfigBackend config;
        start(config);
        QSignalSpy problems(&config, &ConfigBackend::problemsChanged);

        write(m_user, "[bar]\nheight = \n");
        QTRY_VERIFY(problems.count() > 0);

        QCOMPARE(at(config.values(), QStringLiteral("bar.height")).toLongLong(), 40);
        QCOMPARE(config.problems().first().toMap().value(QStringLiteral("line")).toInt(), 2);
    }

    void keepsTheDefaultsWhileTheirFileIsSaved()
    {
        write(m_user, "[bar]\nheight = 40\n");
        ConfigBackend config;
        start(config);

        write(m_defaults, "");
        QTest::qWait(100);
        QCOMPARE(at(config.defaults(), QStringLiteral("bar.height")).toLongLong(), 32);
        QCOMPARE(at(config.values(), QStringLiteral("bar.height")).toLongLong(), 40);
        QVERIFY(config.problems().isEmpty());

        write(m_defaults, defaults + "mode = \"auto\"\n");
        QTRY_COMPARE(at(config.defaults(), QStringLiteral("bar.mode")).toString(), QStringLiteral("auto"));
    }

    void reportsEmptyDefaultsAtTheStart()
    {
        write(m_defaults, "");
        ConfigBackend config;
        start(config);

        QCOMPARE(config.problems().first().toMap().value(QStringLiteral("reason")).toString(),
                 QStringLiteral("is empty"));
    }

    void followsAFileThatAppearsAndIsReplaced()
    {
        ConfigBackend config;
        start(config);
        QSignalSpy values(&config, &ConfigBackend::valuesChanged);

        write(m_user, "[bar]\nheight = 40\n");
        QTRY_COMPARE(at(config.values(), QStringLiteral("bar.height")).toLongLong(), 40);

        const QString replacement = m_user + QStringLiteral(".new");
        write(replacement, "[bar]\nheight = 48\n");
        QFile::remove(m_user);
        QVERIFY(QFile::rename(replacement, m_user));
        QTRY_COMPARE(at(config.values(), QStringLiteral("bar.height")).toLongLong(), 48);
    }

private:
    void start(ConfigBackend &config)
    {
        config.classBegin();
        config.setDefaultsPath(m_defaults);
        config.setUserPath(m_user);
        config.componentComplete();
    }

    QTemporaryDir m_dir;
    QString m_defaults;
    QString m_user;
};

QTEST_GUILESS_MAIN(ConfigBackendTest)
#include "ConfigBackend.test.moc"
