#pragma once

#include <QByteArray>
#include <QObject>
#include <QString>

class QLocalSocket;

// Hyprland's window options, read over its control socket in `directory` and
// read again whenever its event socket reports the configuration reloaded.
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

    explicit CompositorHyprland(const QString &directory, QObject *parent = nullptr);

    Options options() const { return m_options; }

    // Each takes a `j/getoption` answer and gives -1 when it holds no value.
    static int parseInt(const QByteArray &json);
    static qreal parseFloat(const QByteArray &json);
    // The four sides of a `css` answer, top first, as CSS writes them; a
    // shorter list repeats as CSS does.
    static Options parseGaps(const QByteArray &json, Options options);

signals:
    void optionsChanged();

private:
    void listen();
    void refresh();

    QString m_directory;
    QLocalSocket *m_events = nullptr;
    QByteArray m_eventBuffer;
    Options m_options;
    // Bumped by each refresh, so that answers of an older one are dropped.
    int m_generation = 0;
};
