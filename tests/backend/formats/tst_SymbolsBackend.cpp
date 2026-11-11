#include "SymbolsBackend.h"

#include <QRegularExpression>
#include <QTest>

namespace {

// The icon font of the shell.
const QString family = QStringLiteral("Material Symbols Rounded");

QList<qreal> coordinates(const QString &path)
{
    QList<qreal> numbers;
    for (const QString &word :
         path.split(QRegularExpression(QStringLiteral("[MLC ]")), Qt::SkipEmptyParts))
        numbers.append(word.toDouble());
    return numbers;
}

} // namespace

class SymbolsBackendTest : public QObject {
    Q_OBJECT

public:
    static void initMain() { qputenv("QT_QPA_PLATFORM", "offscreen"); }

private slots:
    // The outlined glyph of "home" has three contours at any FILL, its filled
    // glyph one.
    void drawsTheFilledGlyphAtFullFill()
    {
        SymbolsBackend symbols;
        const QString outlined = symbols.outline(family, QStringLiteral("home"),
                                                 { { QStringLiteral("FILL"), 0 } }, 24);
        const QString filled = symbols.outline(family, QStringLiteral("home"),
                                               { { QStringLiteral("FILL"), 1 } }, 24);

        QCOMPARE(outlined.count(QLatin1Char('M')), 3);
        QCOMPARE(filled.count(QLatin1Char('M')), 1);
    }

    void drawsInTheEm()
    {
        SymbolsBackend symbols;
        const QList<qreal> small =
                coordinates(symbols.outline(family, QStringLiteral("home"), { }, 24));
        const QList<qreal> large =
                coordinates(symbols.outline(family, QStringLiteral("home"), { }, 48));

        QVERIFY(!small.isEmpty());
        QCOMPARE(large.size(), small.size());
        for (qsizetype i = 0; i < small.size(); ++i) {
            QVERIFY2(small.at(i) >= 0 && small.at(i) <= 24,
                     qPrintable(QString::number(small.at(i))));
            QVERIFY(qAbs(large.at(i) - 2 * small.at(i)) <= 0.02);
        }
    }

    void givesNothingForAMissingFamily()
    {
        SymbolsBackend symbols;
        QVERIFY(symbols.outline(QStringLiteral("No Such Family"), QStringLiteral("home"), { }, 24)
                        .isEmpty());
    }

    void givesNothingForANameThatIsNotAnIcon()
    {
        SymbolsBackend symbols;
        QTest::ignoreMessage(
                QtWarningMsg,
                "SymbolsBackend: no_such_icon is not one glyph in Material Symbols Rounded");
        QVERIFY(symbols.outline(family, QStringLiteral("no_such_icon"), { }, 24).isEmpty());
        // Warned once.
        QVERIFY(symbols.outline(family, QStringLiteral("no_such_icon"), { }, 24).isEmpty());
    }

    void givesNothingForAnAxisThatIsNotATag()
    {
        SymbolsBackend symbols;
        QTest::ignoreMessage(QtWarningMsg, "SymbolsBackend: FILLED is not an axis tag");
        QVERIFY(symbols.outline(family, QStringLiteral("home"), { { QStringLiteral("FILLED"), 1 } },
                                24)
                        .isEmpty());
    }
};

QTEST_MAIN(SymbolsBackendTest)
#include "tst_SymbolsBackend.moc"
