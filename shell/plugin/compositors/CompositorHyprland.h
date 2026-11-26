#pragma once

#include <QByteArray>
#include <QHash>
#include <QObject>
#include <QString>
#include <QStringList>

#include <bit>

class QLocalSocket;

// Hyprland's window options and the main keyboard's layouts, read over its
// control socket in `directory` and read again when its event socket reports
// the configuration reloaded or, for the layouts, a layout switched. The
// layer rules it is given are set again after each reload, which drops them.
class CompositorHyprland final : public QObject {
    Q_OBJECT

public:
    struct Options {
        int radius = -1;
        qreal roundingPower = -1;
        int gapTop = -1;
        int gapRight = -1;
        int gapBottom = -1;
        int gapLeft = -1;
        int borderSize = -1;

        // Exact, to tell whether the options changed: roundingPower compares
        // bit by bit, since -Wfloat-equal rejects == on a floating point value.
        bool operator==(const Options &other) const
        {
            const bool sameRoundingPower = std::bit_cast<quint64>(roundingPower)
                    == std::bit_cast<quint64>(other.roundingPower);
            return sameRoundingPower && radius == other.radius && gapTop == other.gapTop
                    && gapRight == other.gapRight && gapBottom == other.gapBottom
                    && gapLeft == other.gapLeft && borderSize == other.borderSize;
        }
    };

    struct KeyboardLayouts {
        // XKB layout codes, such as "us".
        QStringList codes;
        int activeIndex = -1;

        bool operator==(const KeyboardLayouts &) const = default;
    };

    explicit CompositorHyprland(const QString &directory, QObject *parent = nullptr);

    Options options() const { return m_options; }
    KeyboardLayouts keyboardLayouts() const { return m_keyboardLayouts; }
    // Switches every keyboard to the main keyboard's layout at `index`.
    void setKeyboardLayout(int index);
    // Blurs what lies under the layers of `layerNamespace`, or not, and only
    // under pixels more opaque than `ignoreAlpha`, through a Lua layer rule.
    void setLayerBlur(const QString &layerNamespace, bool blur, qreal ignoreAlpha);

    // Each takes a `j/getoption` answer and gives -1 when it holds no value.
    static int parseInt(const QByteArray &json);
    static qreal parseFloat(const QByteArray &json);
    // The four sides of a `css` answer, top first, as CSS writes them; a
    // shorter list repeats as CSS does.
    static Options parseGaps(const QByteArray &json, Options options);
    // The keyboard marked main in a `j/devices` answer, or the first one.
    static KeyboardLayouts parseDevices(const QByteArray &json);
    // The `eval` request that sets that rule, named for the namespace so that
    // setting it again replaces it; empty for a namespace that is not letters,
    // digits, `-` and `_`, or an alpha that is not from 0 to 1.
    static QByteArray layerBlurRequest(const QString &layerNamespace, bool blur, qreal ignoreAlpha);

signals:
    void optionsChanged();
    void keyboardLayoutsChanged();

private:
    void listen();
    void refresh();
    void refreshKeyboardLayouts();
    void sendLayerRules();

    QString m_directory;
    QLocalSocket *m_events = nullptr;
    QByteArray m_eventBuffer;
    Options m_options;
    KeyboardLayouts m_keyboardLayouts;
    // By namespace.
    QHash<QString, QByteArray> m_layerRules;
    // Bumped by each refresh, so that answers of an older one are dropped.
    int m_generation = 0;
};
