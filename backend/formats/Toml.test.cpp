#include "Toml.h"

#include <QTest>

class TomlTest : public QObject {
    Q_OBJECT

private slots:
    void readsValuesOfEveryKind()
    {
        const Toml::Document document = Toml::parse(QStringLiteral(
            "name = \"flexoki\"\n"
            "count = 3\n"
            "share = 0.5\n"
            "on = true\n"
            "list = [1, 2]\n"
            "\n"
            "[theme.colors]\n"
            "accent = \"orange\"\n"));

        QVERIFY(document.ok);
        QCOMPARE(document.value.value(QStringLiteral("name")).toString(), QStringLiteral("flexoki"));
        QCOMPARE(document.value.value(QStringLiteral("count")).typeId(), QMetaType::LongLong);
        QCOMPARE(document.value.value(QStringLiteral("share")).toDouble(), 0.5);
        QCOMPARE(document.value.value(QStringLiteral("on")).toBool(), true);
        QCOMPARE(document.value.value(QStringLiteral("list")).toList().size(), 2);
        const QVariantMap colors = document.value.value(QStringLiteral("theme")).toMap()
                                       .value(QStringLiteral("colors")).toMap();
        QCOMPARE(colors.value(QStringLiteral("accent")).toString(), QStringLiteral("orange"));
    }

    void givesEachKeyItsLine()
    {
        const Toml::Document document = Toml::parse(QStringLiteral(
            "top = 1\n"
            "\n"
            "[theme]\n"
            "name = \"x\"\n"));

        QCOMPARE(document.lines.value(QStringLiteral("top")), 1);
        QCOMPARE(document.lines.value(QStringLiteral("theme.name")), 4);
    }

    void reportsWhereTheTextBreaks()
    {
        const Toml::Document document = Toml::parse(QStringLiteral(
            "fine = 1\n"
            "broken = \n"));

        QVERIFY(!document.ok);
        QCOMPARE(document.errorLine, 2);
        QVERIFY(!document.reason.isEmpty());
    }
};

QTEST_GUILESS_MAIN(TomlTest)
#include "Toml.test.moc"
