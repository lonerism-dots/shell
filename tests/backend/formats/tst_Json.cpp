#include "Json.h"

#include <QTest>

class JsonTest : public QObject {
    Q_OBJECT

private slots:
    void readsAnObject()
    {
        const QVariantMap document =
                Json().read(QStringLiteral("{ \"name\": \"flexoki\", \"count\": 3 }"));
        QCOMPARE(document.value(QStringLiteral("ok")).toBool(), true);
        const QVariantMap value = document.value(QStringLiteral("value")).toMap();
        QCOMPARE(value.value(QStringLiteral("name")).toString(), QStringLiteral("flexoki"));
        QCOMPARE(value.value(QStringLiteral("count")).toInt(), 3);
    }

    void readsTheLineOfAnError()
    {
        const QVariantMap document = Json().read(QStringLiteral("{\n  \"a\": 1,\n  \"b\": \n}\n"));
        QCOMPARE(document.value(QStringLiteral("ok")).toBool(), false);
        QCOMPARE(document.value(QStringLiteral("errorLine")).toInt(), 4);
        QVERIFY(!document.value(QStringLiteral("reason")).toString().isEmpty());
    }

    void countsLinesPastTextThatIsNotAscii()
    {
        const QVariantMap document =
                Json().read(QStringLiteral("{\n  \"a\": \"ééé\",\n  broken\n}\n"));
        QCOMPARE(document.value(QStringLiteral("errorLine")).toInt(), 3);
    }

    void rejectsEmptyText()
    {
        QCOMPARE(Json().read(QString()).value(QStringLiteral("ok")).toBool(), false);
    }
};

QTEST_GUILESS_MAIN(JsonTest)
#include "tst_Json.moc"
