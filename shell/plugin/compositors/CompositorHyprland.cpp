#include "CompositorHyprland.h"

#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocalSocket>
#include <QRegularExpression>
#include <QStringList>
#include <QTimer>

#include <functional>
#include <memory>
#include <utility>

namespace {

constexpr int RequestTimeoutMs = 500;

// One request on a fresh connection, answered once: with what the socket sent
// before closing, or with nothing on an error or after the timeout.
void request(const QString &path, const QByteArray &text, QObject *context,
             std::function<void(QByteArray)> handler)
{
    auto *socket = new QLocalSocket(context);
    auto *timeout = new QTimer(socket);
    auto answer = std::make_shared<QByteArray>();
    auto finished = std::make_shared<bool>(false);

    const auto finish = [socket, answer, finished, handler = std::move(handler)] {
        if (*finished)
            return;
        *finished = true;
        if (socket->isOpen())
            answer->append(socket->readAll());
        socket->abort();
        socket->deleteLater();
        handler(*answer);
    };

    QObject::connect(socket, &QLocalSocket::connected, socket, [socket, text] {
        socket->write(text);
        socket->flush();
    });
    QObject::connect(socket, &QLocalSocket::readyRead, socket,
                     [socket, answer] { answer->append(socket->readAll()); });
    QObject::connect(socket, &QLocalSocket::disconnected, socket, finish);
    QObject::connect(socket, &QLocalSocket::errorOccurred, socket, finish);
    QObject::connect(timeout, &QTimer::timeout, socket, finish);

    timeout->setSingleShot(true);
    timeout->start(RequestTimeoutMs);
    socket->connectToServer(path);
}

} // namespace

CompositorHyprland::CompositorHyprland(const QString &directory, QObject *parent)
    : QObject(parent), m_directory(directory)
{
    listen();
    refresh();
    refreshKeyboardLayouts();
}

void CompositorHyprland::setKeyboardLayout(int index)
{
    if (index < 0 || index >= m_keyboardLayouts.codes.size()
        || index == m_keyboardLayouts.activeIndex)
        return;
    request(m_directory + QStringLiteral("/.socket.sock"),
            QByteArrayLiteral("switchxkblayout all ") + QByteArray::number(index), this,
            [this](const QByteArray &) { refreshKeyboardLayouts(); });
}

void CompositorHyprland::setLayerBlur(const QString &layerNamespace, bool blur, qreal ignoreAlpha)
{
    const QByteArray rule = layerBlurRequest(layerNamespace, blur, ignoreAlpha);
    // #FIXME Every instance of the shell sends this same rule, so a second one
    // overwrites the blur of the first, which sends it again only when
    // Hyprland reloads its config.
    if (rule.isEmpty() || m_layerRules.value(layerNamespace) == rule)
        return;
    m_layerRules.insert(layerNamespace, rule);
    request(m_directory + QStringLiteral("/.socket.sock"), rule, this, [](const QByteArray &) { });
}

QByteArray CompositorHyprland::layerBlurRequest(const QString &layerNamespace, bool blur,
                                                qreal ignoreAlpha)
{
    static const QRegularExpression plain(QStringLiteral("^[A-Za-z0-9_-]+$"));
    if (!plain.match(layerNamespace).hasMatch() || !(ignoreAlpha >= 0 && ignoreAlpha <= 1))
        return { };
    return QStringLiteral(
                   "eval hl.layer_rule({ name = \"%1-blur\", match = { namespace = \"^%1$\" }, blur = %2, ignore_alpha = %3 })")
            .arg(layerNamespace, blur ? QStringLiteral("true") : QStringLiteral("false"),
                 QString::number(ignoreAlpha, 'f', 3))
            .toUtf8();
}

void CompositorHyprland::sendLayerRules()
{
    for (const QByteArray &rule : std::as_const(m_layerRules))
        request(m_directory + QStringLiteral("/.socket.sock"), rule, this,
                [](const QByteArray &) { });
}

CompositorHyprland::KeyboardLayouts CompositorHyprland::parseDevices(const QByteArray &json)
{
    const QJsonArray keyboards =
            QJsonDocument::fromJson(json).object().value(QStringLiteral("keyboards")).toArray();
    if (keyboards.isEmpty())
        return { };

    QJsonObject chosen = keyboards.first().toObject();
    for (const QJsonValue &entry : keyboards) {
        if (entry.toObject().value(QStringLiteral("main")).toBool()) {
            chosen = entry.toObject();
            break;
        }
    }

    KeyboardLayouts layouts;
    for (const QString &code :
         chosen.value(QStringLiteral("layout")).toString().split(QLatin1Char(',')))
        layouts.codes.append(code.trimmed());
    const int index = chosen.value(QStringLiteral("active_layout_index")).toInt(-1);
    layouts.activeIndex = index >= 0 && index < layouts.codes.size() ? index : -1;
    return layouts;
}

void CompositorHyprland::refreshKeyboardLayouts()
{
    request(m_directory + QStringLiteral("/.socket.sock"), "j/devices", this,
            [this](const QByteArray &answer) {
                const KeyboardLayouts layouts = parseDevices(answer);
                if (layouts == m_keyboardLayouts)
                    return;
                m_keyboardLayouts = layouts;
                emit keyboardLayoutsChanged();
            });
}

int CompositorHyprland::parseInt(const QByteArray &json)
{
    const QJsonObject object = QJsonDocument::fromJson(json).object();
    return object.contains(QStringLiteral("int")) ? object.value(QStringLiteral("int")).toInt()
                                                  : -1;
}

qreal CompositorHyprland::parseFloat(const QByteArray &json)
{
    const QJsonObject object = QJsonDocument::fromJson(json).object();
    return object.contains(QStringLiteral("float"))
            ? object.value(QStringLiteral("float")).toDouble()
            : -1;
}

CompositorHyprland::Options CompositorHyprland::parseGaps(const QByteArray &json, Options options)
{
    const QString css =
            QJsonDocument::fromJson(json).object().value(QStringLiteral("css")).toString();
    const QStringList parts = css.split(QLatin1Char(' '), Qt::SkipEmptyParts);
    QList<int> sides;
    for (const QString &part : parts) {
        bool ok = false;
        const int value = part.toInt(&ok);
        if (!ok)
            return options;
        sides.append(value);
    }

    switch (sides.size()) {
    case 1:
        sides = { sides[0], sides[0], sides[0], sides[0] };
        break;
    case 2:
        sides = { sides[0], sides[1], sides[0], sides[1] };
        break;
    case 3:
        sides = { sides[0], sides[1], sides[2], sides[1] };
        break;
    case 4:
        break;
    default:
        return options;
    }

    options.gapTop = sides[0];
    options.gapRight = sides[1];
    options.gapBottom = sides[2];
    options.gapLeft = sides[3];
    return options;
}

void CompositorHyprland::listen()
{
    m_events = new QLocalSocket(this);
    connect(m_events, &QLocalSocket::readyRead, this, [this] {
        m_eventBuffer.append(m_events->readAll());
        bool reloaded = false;
        bool layoutSwitched = false;
        qsizetype end = m_eventBuffer.indexOf('\n');
        while (end != -1) {
            if (m_eventBuffer.startsWith("configreloaded"))
                reloaded = true;
            if (m_eventBuffer.startsWith("activelayout>>"))
                layoutSwitched = true;
            m_eventBuffer.remove(0, end + 1);
            end = m_eventBuffer.indexOf('\n');
        }
        if (reloaded) {
            sendLayerRules();
            refresh();
        }
        if (reloaded || layoutSwitched)
            refreshKeyboardLayouts();
    });
    m_events->connectToServer(m_directory + QStringLiteral("/.socket2.sock"));
}

void CompositorHyprland::refresh()
{
    const int generation = ++m_generation;
    const QString path = m_directory + QStringLiteral("/.socket.sock");
    auto options = std::make_shared<Options>();
    auto waiting = std::make_shared<int>(4);

    const auto done = [this, generation, options, waiting] {
        if (--*waiting > 0 || generation != m_generation)
            return;
        if (*options == m_options)
            return;
        m_options = *options;
        emit optionsChanged();
    };

    request(path, "j/getoption decoration:rounding", this,
            [options, done](const QByteArray &answer) {
                options->radius = parseInt(answer);
                done();
            });
    request(path, "j/getoption decoration:rounding_power", this,
            [options, done](const QByteArray &answer) {
                options->roundingPower = parseFloat(answer);
                done();
            });
    request(path, "j/getoption general:gaps_out", this, [options, done](const QByteArray &answer) {
        *options = parseGaps(answer, *options);
        done();
    });
    request(path, "j/getoption general:border_size", this,
            [options, done](const QByteArray &answer) {
                options->borderSize = parseInt(answer);
                done();
            });
}
