#include "ThemeBackend.h"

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

const QByteArray dark = "{ \"name\": \"Dark\", \"version\": \"1.0.0\", \"scheme\": \"dark\" }";
const QByteArray light = "{ \"name\": \"Light\", \"version\": \"1.0.0\", \"scheme\": \"light\" }";
const QByteArray darkColors = "[palette]\nblack = \"#100F0F\"\nwhite = \"#fffcf0\"\n\n"
                              "[roles]\nsurface = \"black\"\nonSurface = \"white\"\n";
const QByteArray lightColors = "[palette]\nblack = \"#100f0f\"\nwhite = \"#fffcf0\"\n\n"
                               "[roles]\nsurface = \"white\"\nonSurface = \"black\"\n";

}

class ThemeBackendTest : public QObject {
    Q_OBJECT

private slots:
    void init()
    {
        QVERIFY(m_dir.isValid());
        const QString base = m_dir.filePath(QLatin1String(QTest::currentTestFunction()));
        m_user = base + QStringLiteral("/home/lonerism/themes");
        m_shipped = base + QStringLiteral("/default/themes");
        write(m_shipped + QStringLiteral("/dark/manifest.json"), dark);
        write(m_shipped + QStringLiteral("/dark/colors.toml"), darkColors);
        write(m_shipped + QStringLiteral("/light/manifest.json"), light);
        write(m_shipped + QStringLiteral("/light/colors.toml"), lightColors);
    }

    void appliesTheNamedTheme()
    {
        ThemeBackend theme;
        start(theme, QStringLiteral("light"));

        QCOMPARE(theme.current(), QStringLiteral("light"));
        QCOMPARE(theme.scheme(), QStringLiteral("light"));
        QCOMPARE(theme.colors().value(QStringLiteral("surface")).toString(), QStringLiteral("#fffcf0"));
        QCOMPARE(theme.themes().size(), 2);
        QVERIFY(theme.problems().isEmpty());
    }

    void givesTonesInLowerCase()
    {
        ThemeBackend theme;
        start(theme, QStringLiteral("dark"));

        QCOMPARE(theme.colors().value(QStringLiteral("surface")).toString(), QStringLiteral("#100f0f"));
    }

    void fallsBackWhenTheNamedThemeIsMissingAtStart()
    {
        ThemeBackend theme;
        start(theme, QStringLiteral("nowhere"));

        QCOMPARE(theme.current(), QStringLiteral("dark"));
        QCOMPARE(theme.problems().size(), 1);
    }

    void rejectsAThemeWithoutARole()
    {
        write(m_shipped + QStringLiteral("/light/colors.toml"),
              "[palette]\nwhite = \"#fffcf0\"\n\n[roles]\nsurface = \"white\"\n");
        ThemeBackend theme;
        start(theme, QStringLiteral("light"));

        QCOMPARE(theme.current(), QStringLiteral("dark"));
        QCOMPARE(theme.problems().first().toMap().value(QStringLiteral("key")).toString(),
                 QStringLiteral("roles.onSurface"));
    }

    void rejectsARoleWithoutItsTone()
    {
        write(m_shipped + QStringLiteral("/light/colors.toml"),
              "[palette]\nwhite = \"#fffcf0\"\n\n[roles]\nsurface = \"white\"\nonSurface = \"ink\"\n");
        ThemeBackend theme;
        start(theme, QStringLiteral("light"));

        QCOMPARE(theme.current(), QStringLiteral("dark"));
        const QVariantMap problem = theme.problems().first().toMap();
        QCOMPARE(problem.value(QStringLiteral("key")).toString(), QStringLiteral("roles.onSurface"));
        QCOMPARE(problem.value(QStringLiteral("line")).toInt(), 6);
    }

    void rejectsAToneThatIsNoColor()
    {
        write(m_shipped + QStringLiteral("/light/colors.toml"),
              "[palette]\nblack = \"#100f0f\"\nwhite = \"white\"\n\n"
              "[roles]\nsurface = \"white\"\nonSurface = \"black\"\n");
        ThemeBackend theme;
        start(theme, QStringLiteral("light"));

        QCOMPARE(theme.current(), QStringLiteral("dark"));
        QCOMPARE(theme.problems().first().toMap().value(QStringLiteral("key")).toString(),
                 QStringLiteral("palette.white"));
    }

    void givesARoleItsAlpha()
    {
        write(m_shipped + QStringLiteral("/light/colors.toml"),
              "[palette]\nblack = \"#100f0f\"\nwhite = \"#fffcf0\"\n\n"
              "[roles]\nsurface = { tone = \"white\", alpha = 0.5 }\nonSurface = \"black\"\n");
        ThemeBackend theme;
        start(theme, QStringLiteral("light"));

        QCOMPARE(theme.current(), QStringLiteral("light"));
        QCOMPARE(theme.colors().value(QStringLiteral("surface")).toString(), QStringLiteral("#80fffcf0"));
        QCOMPARE(theme.colors().value(QStringLiteral("onSurface")).toString(), QStringLiteral("#100f0f"));
    }

    void rejectsAnAlphaOutOfRange()
    {
        write(m_shipped + QStringLiteral("/light/colors.toml"),
              "[palette]\nblack = \"#100f0f\"\nwhite = \"#fffcf0\"\n\n"
              "[roles]\nsurface = { tone = \"white\", alpha = 1.5 }\nonSurface = \"black\"\n");
        ThemeBackend theme;
        start(theme, QStringLiteral("light"));

        QCOMPARE(theme.current(), QStringLiteral("dark"));
        QCOMPARE(theme.problems().first().toMap().value(QStringLiteral("key")).toString(),
                 QStringLiteral("roles.surface"));
    }

    void reportsAnUnknownRoleAndStillApplies()
    {
        write(m_shipped + QStringLiteral("/light/colors.toml"), lightColors + "glow = \"white\"\n");
        ThemeBackend theme;
        start(theme, QStringLiteral("light"));

        QCOMPARE(theme.current(), QStringLiteral("light"));
        QCOMPARE(theme.problems().first().toMap().value(QStringLiteral("key")).toString(),
                 QStringLiteral("roles.glow"));
    }

    void rejectsAManifestWithoutAScheme()
    {
        write(m_shipped + QStringLiteral("/light/manifest.json"),
              "{ \"name\": \"Light\", \"version\": \"1.0.0\" }");
        ThemeBackend theme;
        start(theme, QStringLiteral("light"));

        QCOMPARE(theme.current(), QStringLiteral("dark"));
        QCOMPARE(theme.themes().size(), 1);
    }

    void letsThePersonsThemeHideAShippedOne()
    {
        write(m_user + QStringLiteral("/light/manifest.json"), light);
        write(m_user + QStringLiteral("/light/colors.toml"),
              "[palette]\nblack = \"#000000\"\nwhite = \"#ffffff\"\n\n"
              "[roles]\nsurface = \"white\"\nonSurface = \"black\"\n");
        ThemeBackend theme;
        start(theme, QStringLiteral("light"));

        QCOMPARE(theme.colors().value(QStringLiteral("surface")).toString(), QStringLiteral("#ffffff"));
        QCOMPARE(theme.themes().size(), 2);
    }

    void keepsTheThemeInForceWhenAnEditBreaksIt()
    {
        ThemeBackend theme;
        start(theme, QStringLiteral("light"));
        QSignalSpy problems(&theme, &ThemeBackend::problemsChanged);

        write(m_shipped + QStringLiteral("/light/colors.toml"), "[palette]\n");
        QTRY_VERIFY(problems.count() > 0);

        QCOMPARE(theme.current(), QStringLiteral("light"));
        QCOMPARE(theme.colors().value(QStringLiteral("surface")).toString(), QStringLiteral("#fffcf0"));
    }

    void followsAnEditAndAThemeThatAppears()
    {
        ThemeBackend theme;
        start(theme, QStringLiteral("light"));

        write(m_shipped + QStringLiteral("/light/colors.toml"),
              "[palette]\nblack = \"#100f0f\"\nwhite = \"#eeeeee\"\n\n"
              "[roles]\nsurface = \"white\"\nonSurface = \"black\"\n");
        QTRY_COMPARE(theme.colors().value(QStringLiteral("surface")).toString(), QStringLiteral("#eeeeee"));

        write(m_user + QStringLiteral("/mine/colors.toml"), darkColors);
        write(m_user + QStringLiteral("/mine/manifest.json"), dark);
        QTRY_COMPARE(theme.themes().size(), 3);
    }

private:
    void start(ThemeBackend &theme, const QString &name)
    {
        theme.classBegin();
        theme.setDirectories({ m_user, m_shipped });
        theme.setRequiredRoles({ QStringLiteral("surface"), QStringLiteral("onSurface") });
        theme.setFallbackName(QStringLiteral("dark"));
        theme.setName(name);
        theme.componentComplete();
    }

    QTemporaryDir m_dir;
    QString m_user;
    QString m_shipped;
};

QTEST_GUILESS_MAIN(ThemeBackendTest)
#include "ThemeBackend.test.moc"
