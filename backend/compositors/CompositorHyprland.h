#pragma once

#include <QByteArray>
#include <QObject>
#include <QString>
#include <QStringList>

class QLocalSocket;

// Hyprland's window options and the main keyboard's layouts, read over its
// control socket in `directory` and read again when its event socket reports
// the configuration reloaded or, for the layouts, a layout switched.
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

        bool operator==(const Options &) const = default;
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

    // Each takes a `j/getoption` answer and gives -1 when it holds no value.
    static int parseInt(const QByteArray &json);
    static qreal parseFloat(const QByteArray &json);
    // The four sides of a `css` answer, top first, as CSS writes them; a
    // shorter list repeats as CSS does.
    static Options parseGaps(const QByteArray &json, Options options);
    // The keyboard marked main in a `j/devices` answer, or the first one.
    static KeyboardLayouts parseDevices(const QByteArray &json);

signals:
    void optionsChanged();
    void keyboardLayoutsChanged();

private:
    void listen();
    void refresh();
    void refreshKeyboardLayouts();

    QString m_directory;
    QLocalSocket *m_events = nullptr;
    QByteArray m_eventBuffer;
    Options m_options;
    KeyboardLayouts m_keyboardLayouts;
    // Bumped by each refresh, so that answers of an older one are dropped.
    int m_generation = 0;
};
