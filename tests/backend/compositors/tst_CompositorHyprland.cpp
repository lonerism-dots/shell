#include "CompositorHyprland.h"

#include <QLocalServer>
#include <QLocalSocket>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>

namespace {

// Answers `j/getoption <name>` and `j/<name>` with the JSON in `answers` for
// that name, keeps every request in `requests`, and sends what `send` is given
// to every connection to the event socket.
class FakeHyprland : public QObject {
public:
    explicit FakeHyprland(const QString &directory)
    {
        m_control.listen(directory + QStringLiteral("/.socket.sock"));
        m_events.listen(directory + QStringLiteral("/.socket2.sock"));

        connect(&m_control, &QLocalServer::newConnection, this, [this] {
            QLocalSocket *socket = m_control.nextPendingConnection();
            connect(socket, &QLocalSocket::readyRead, socket, [this, socket] {
                const QByteArray request = socket->readAll();
                requests.append(request);
                const QByteArray option = "j/getoption ";
                const QByteArray name =
                        request.startsWith(option) ? request.mid(option.size()) : request.mid(2);
                socket->write(answers.value(name));
                socket->flush();
                socket->disconnectFromServer();
            });
        });
        connect(&m_events, &QLocalServer::newConnection, this,
                [this] { m_listeners.append(m_events.nextPendingConnection()); });
    }

    void send(const QByteArray &event)
    {
        for (QLocalSocket *socket : std::as_const(m_listeners)) {
            socket->write(event);
            socket->flush();
        }
    }

    bool listening() const { return !m_listeners.isEmpty(); }

    QHash<QByteArray, QByteArray> answers;
    QList<QByteArray> requests;

private:
    QLocalServer m_control;
    QLocalServer m_events;
    QList<QLocalSocket *> m_listeners;
};

const QByteArray rounding = R"({"option": "decoration:rounding", "int": 20, "set": true })";
const QByteArray power =
        R"({"option": "decoration:rounding_power", "float": 3.000000, "set": true })";
const QByteArray gaps = R"({"option": "general:gaps_out", "css": "8 8 8 8", "set": true })";
const QByteArray border = R"({"option": "general:border_size", "int": 0, "set": true })";
const QByteArray devices = R"({"keyboards": [
    {"name": "virtual", "layout": "us", "active_layout_index": 0, "main": false},
    {"name": "main", "layout": "us,ru", "active_layout_index": 1, "main": true}]})";

} // namespace

class CompositorHyprlandTest : public QObject {
    Q_OBJECT

private slots:
    void parsesEachKindOfAnswer()
    {
        QCOMPARE(CompositorHyprland::parseInt(rounding), 20);
        QCOMPARE(CompositorHyprland::parseFloat(power), 3.0);
        QCOMPARE(CompositorHyprland::parseInt(power), -1);
        QCOMPARE(CompositorHyprland::parseInt("not json"), -1);
    }

    void spreadsGapsAsCssDoes()
    {
        const auto gapsOf = [](const QByteArray &css) {
            return CompositorHyprland::parseGaps(R"({"css": ")" + css + R"("})", { });
        };

        CompositorHyprland::Options one = gapsOf("8");
        QCOMPARE(QList<int>({ one.gapTop, one.gapRight, one.gapBottom, one.gapLeft }),
                 QList<int>({ 8, 8, 8, 8 }));
        CompositorHyprland::Options two = gapsOf("4 8");
        QCOMPARE(QList<int>({ two.gapTop, two.gapRight, two.gapBottom, two.gapLeft }),
                 QList<int>({ 4, 8, 4, 8 }));
        CompositorHyprland::Options four = gapsOf("1 2 3 4");
        QCOMPARE(QList<int>({ four.gapTop, four.gapRight, four.gapBottom, four.gapLeft }),
                 QList<int>({ 1, 2, 3, 4 }));
        QCOMPARE(gapsOf("8 x").gapTop, -1);
    }

    void takesTheMainKeyboardsLayouts()
    {
        const CompositorHyprland::KeyboardLayouts layouts =
                CompositorHyprland::parseDevices(devices);
        QCOMPARE(layouts.codes, QStringList({ QStringLiteral("us"), QStringLiteral("ru") }));
        QCOMPARE(layouts.activeIndex, 1);
        QCOMPARE(CompositorHyprland::parseDevices("{}").activeIndex, -1);
    }

    void rereadsTheLayoutsWhenOneSwitches()
    {
        QTemporaryDir directory;
        FakeHyprland hyprland(directory.path());
        hyprland.answers = { { "devices", devices } };

        CompositorHyprland compositor(directory.path());
        QSignalSpy changed(&compositor, &CompositorHyprland::keyboardLayoutsChanged);
        QTRY_COMPARE(changed.count(), 1);
        QCOMPARE(compositor.keyboardLayouts().activeIndex, 1);

        QTRY_VERIFY(hyprland.listening());
        hyprland.answers["devices"] = QByteArray(devices).replace(R"("active_layout_index": 1)",
                                                                  R"("active_layout_index": 0)");
        hyprland.send("activelayout>>main,English (US)\n");
        QTRY_COMPARE(changed.count(), 2);
        QCOMPARE(compositor.keyboardLayouts().activeIndex, 0);
    }

    void readsTheOptionsAndRereadsThemOnReload()
    {
        QTemporaryDir directory;
        FakeHyprland hyprland(directory.path());
        hyprland.answers = {
            { "decoration:rounding", rounding },
            { "decoration:rounding_power", power },
            { "general:gaps_out", gaps },
            { "general:border_size", border },
        };

        CompositorHyprland compositor(directory.path());
        QSignalSpy changed(&compositor, &CompositorHyprland::optionsChanged);
        QTRY_COMPARE(changed.count(), 1);
        QCOMPARE(compositor.options().radius, 20);
        QCOMPARE(compositor.options().roundingPower, 3.0);
        QCOMPARE(compositor.options().gapTop, 8);
        QCOMPARE(compositor.options().borderSize, 0);

        QTRY_VERIFY(hyprland.listening());
        hyprland.answers["decoration:rounding"] = R"({"int": 12})";
        hyprland.send("workspace>>2\nconfigreloaded>>\n");
        QTRY_COMPARE(changed.count(), 2);
        QCOMPARE(compositor.options().radius, 12);
    }

    void buildsTheLayerBlurRule()
    {
        QCOMPARE(
                CompositorHyprland::layerBlurRequest(QStringLiteral("lonerism-drawers"), true,
                                                     0.92),
                QByteArray(
                        R"(eval hl.layer_rule({ name = "lonerism-drawers-blur", match = { namespace = "^lonerism-drawers$" }, blur = true, ignore_alpha = 0.920 }))"));
        QVERIFY(CompositorHyprland::layerBlurRequest(QStringLiteral("lonerism-drawers"), false, 0)
                        .contains("blur = false"));
        QVERIFY(CompositorHyprland::layerBlurRequest(QStringLiteral("a\" }) os.exit() --"), true,
                                                     0.5)
                        .isEmpty());
        QVERIFY(CompositorHyprland::layerBlurRequest(QStringLiteral("lonerism-drawers"), true, 1.5)
                        .isEmpty());
        QVERIFY(CompositorHyprland::layerBlurRequest(QStringLiteral("lonerism-drawers"), true,
                                                     qQNaN())
                        .isEmpty());
    }

    void setsTheLayerBlurAgainOnReload()
    {
        QTemporaryDir directory;
        FakeHyprland hyprland(directory.path());
        CompositorHyprland compositor(directory.path());
        QTRY_VERIFY(hyprland.listening());

        const QByteArray rule = CompositorHyprland::layerBlurRequest(
                QStringLiteral("lonerism-drawers"), true, 0.92);
        compositor.setLayerBlur(QStringLiteral("lonerism-drawers"), true, 0.92);
        QTRY_COMPARE(hyprland.requests.count(rule), 1);
        compositor.setLayerBlur(QStringLiteral("lonerism-drawers"), true, 0.92);
        QTest::qWait(100);
        QCOMPARE(hyprland.requests.count(rule), 1);

        hyprland.send("configreloaded>>\n");
        QTRY_COMPARE(hyprland.requests.count(rule), 2);
    }

    void leavesEveryOptionUnknownWithoutHyprland()
    {
        QTemporaryDir directory;
        CompositorHyprland compositor(directory.path());
        QTest::qWait(100);

        QCOMPARE(compositor.options(), CompositorHyprland::Options());
    }
};

QTEST_GUILESS_MAIN(CompositorHyprlandTest)
#include "tst_CompositorHyprland.moc"
