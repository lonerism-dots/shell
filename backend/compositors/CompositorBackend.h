#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QtQmlIntegration>

class CompositorHyprland;

// The compositor's window options and keyboard layouts, from the
// implementation for the compositor whose socket location the service gives.
// A value is -1 while the compositor does not tell it.
class CompositorBackend : public QObject {
    Q_OBJECT
    QML_ELEMENT

    // Hyprland's instance directory, holding .socket.sock and .socket2.sock.
    Q_PROPERTY(QString hyprlandDirectory READ hyprlandDirectory WRITE setHyprlandDirectory NOTIFY
                       hyprlandDirectoryChanged)
    // As the user knows it, such as "Hyprland"; empty without one.
    Q_PROPERTY(QString name READ name NOTIFY nameChanged)
    // A window's corner radius, and the exponent of its corner curve: 2 draws
    // a quarter circle, more draws a squarer one.
    Q_PROPERTY(int windowRadius READ windowRadius NOTIFY optionsChanged)
    Q_PROPERTY(qreal windowRoundingPower READ windowRoundingPower NOTIFY optionsChanged)
    // The gaps between tiled windows and the edges of a screen.
    Q_PROPERTY(int outerGapTop READ outerGapTop NOTIFY optionsChanged)
    Q_PROPERTY(int outerGapRight READ outerGapRight NOTIFY optionsChanged)
    Q_PROPERTY(int outerGapBottom READ outerGapBottom NOTIFY optionsChanged)
    Q_PROPERTY(int outerGapLeft READ outerGapLeft NOTIFY optionsChanged)
    Q_PROPERTY(int windowBorderSize READ windowBorderSize NOTIFY optionsChanged)
    // The main keyboard's XKB layout codes, such as "us", and the index of the
    // one in use.
    Q_PROPERTY(QStringList keyboardLayouts READ keyboardLayouts NOTIFY keyboardLayoutsChanged)
    Q_PROPERTY(int keyboardLayoutIndex READ keyboardLayoutIndex NOTIFY keyboardLayoutsChanged)

public:
    explicit CompositorBackend(QObject *parent = nullptr);

    QString hyprlandDirectory() const;
    void setHyprlandDirectory(const QString &directory);
    QString name() const;
    int windowRadius() const;
    qreal windowRoundingPower() const;
    int outerGapTop() const;
    int outerGapRight() const;
    int outerGapBottom() const;
    int outerGapLeft() const;
    int windowBorderSize() const;
    QStringList keyboardLayouts() const;
    int keyboardLayoutIndex() const;

    // Switches every keyboard to the next of the main keyboard's layouts.
    Q_INVOKABLE void nextKeyboardLayout();
    // Blurs what lies under the layers of `layerNamespace`, or not, and only
    // under pixels more opaque than `ignoreAlpha`; kept across reloads of the
    // compositor's configuration.
    Q_INVOKABLE void setLayerBlur(const QString &layerNamespace, bool blur, qreal ignoreAlpha);

signals:
    void hyprlandDirectoryChanged();
    void nameChanged();
    void optionsChanged();
    void keyboardLayoutsChanged();

private:
    QString m_hyprlandDirectory;
    CompositorHyprland *m_hyprland = nullptr;
};
