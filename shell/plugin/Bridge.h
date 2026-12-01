#pragma once

#include "rust/cxx.h"

#include <QList>
#include <QObject>
#include <QQmlEngineExtensionPlugin>
#include <QString>
#include <QStringList>
#include <QVariant>
#include <QVariantList>
#include <QVariantMap>
#include <QtQmlIntegration>

#include <cstddef>
#include <cstdint>
#include <optional>

// --- VALUES ---

// Builds a QVariant like QCborStreamWriter: a map entry is key, then value.
class VariantWriter {
public:
    void append(bool value);
    void append(std::int64_t value);
    void append(double value);
    void append(rust::Str value);
    void appendNull();
    void startArray(std::size_t count);
    void endArray();
    void startMap();
    void endMap();
    void clear();
    QVariant take();

private:
    struct Container {
        bool isMap = false;
        QVariantList array;
        QVariantMap map;
        std::optional<QString> key;
    };

    void add(QVariant value);

    QList<Container> m_open;
    QVariant m_value;
};

// --- QML TYPES ---

// -- Compositor --

namespace rustside {
struct Compositor;
}

class Compositor;

class CompositorSink {
public:
    explicit CompositorSink(Compositor *face);

    void hyprlandDirectoryChanged() const;
    void nameChanged() const;
    void optionsChanged() const;
    void keyboardLayoutsChanged() const;

private:
    Compositor *m_face;
};

// The compositor's window options and keyboard layouts, from the
// implementation for the compositor whose socket location the service gives.
// A value is -1 while the compositor does not tell it.
class Compositor : public QObject {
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
    explicit Compositor(QObject *parent = nullptr);
    ~Compositor() override;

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
    rust::Box<rustside::Compositor> m_rustSide;
};

// -- FileSystem --

// text is set only if ok; missing means nothing is at the path.
class FileSystemRead {
    Q_GADGET
    QML_VALUE_TYPE(fileSystemRead)
    Q_PROPERTY(bool ok MEMBER ok CONSTANT)
    Q_PROPERTY(bool missing MEMBER missing CONSTANT)
    Q_PROPERTY(QString text MEMBER text CONSTANT)
    Q_PROPERTY(QString reason MEMBER reason CONSTANT)

public:
    bool ok = false;
    bool missing = false;
    QString text;
    QString reason;
};

class FileSystemWrite {
    Q_GADGET
    QML_VALUE_TYPE(fileSystemWrite)
    Q_PROPERTY(bool ok MEMBER ok CONSTANT)
    Q_PROPERTY(QString reason MEMBER reason CONSTANT)

public:
    bool ok = false;
    QString reason;
};

namespace rustside {
struct FileSystem;
}

class FileSystem;

class FileSystemSink {
public:
    explicit FileSystemSink(FileSystem *face);

    void changed(rust::Str key, rust::Slice<const rust::String> paths) const;

private:
    FileSystem *m_face;
};

// Operations on small text files run on the thread that draws; listings are
// sorted by name and leave out hidden entries.
class FileSystem : public QObject {
    Q_OBJECT
    QML_ELEMENT

public:
    explicit FileSystem(QObject *parent = nullptr);
    ~FileSystem() override;

    Q_INVOKABLE QStringList directories(const QString &path) const;
    Q_INVOKABLE QStringList files(const QString &path) const;
    Q_INVOKABLE FileSystemRead read(const QString &path) const;
    // Replaces the file in one step, keeping its permissions, and creates the
    // directories it needs.
    Q_INVOKABLE FileSystemWrite write(const QString &path, const QString &text) const;
    // Never a directory; a missing file counts as removed.
    Q_INVOKABLE bool remove(const QString &path) const;
    // newPath must not exist; its parent directories are created.
    Q_INVOKABLE bool rename(const QString &path, const QString &newPath) const;
    // Never a symlink or a file; a missing directory counts as removed.
    Q_INVOKABLE bool removeDirectory(const QString &path) const;
    // Follows a symlink.
    Q_INVOKABLE bool isFile(const QString &path) const;
    // compareContent compares content instead of size and time.
    Q_INVOKABLE void watch(const QString &key, const QStringList &paths, bool compareContent);
    Q_INVOKABLE void unwatch(const QString &key);

signals:
    void changed(const QString &key, const QStringList &changedPaths);

private:
    rust::Box<rustside::FileSystem> m_rustSide;
};

// -- Json --

// value is set only if ok; errorLine counts from 1 and is 0 if ok.
class JsonRead {
    Q_GADGET
    QML_VALUE_TYPE(jsonRead)
    Q_PROPERTY(bool ok MEMBER ok CONSTANT)
    Q_PROPERTY(QVariant value MEMBER value CONSTANT)
    Q_PROPERTY(qint64 errorLine MEMBER errorLine CONSTANT)
    Q_PROPERTY(QString reason MEMBER reason CONSTANT)

public:
    bool ok = false;
    QVariant value;
    qint64 errorLine = 0;
    QString reason;
};

class Json : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit Json(QObject *parent = nullptr);

    Q_INVOKABLE JsonRead read(const QString &text) const;
};

// -- Symbols --

// path is set only if ok; missing means the family is not installed.
class SymbolsOutline {
    Q_GADGET
    QML_VALUE_TYPE(symbolsOutline)
    Q_PROPERTY(bool ok MEMBER ok CONSTANT)
    Q_PROPERTY(bool missing MEMBER missing CONSTANT)
    Q_PROPERTY(QString path MEMBER path CONSTANT)
    Q_PROPERTY(QString reason MEMBER reason CONSTANT)

public:
    bool ok = false;
    bool missing = false;
    QString path;
    QString reason;
};

namespace rustside {
struct Symbols;
}

// The icons of a symbol font, such as Material Symbols: the glyph an icon's
// name shapes to at the font's variable axes, drawn as an SVG path.
class Symbols : public QObject {
    Q_OBJECT
    QML_ELEMENT

public:
    explicit Symbols(QObject *parent = nullptr);
    ~Symbols() override;

    // In pixels of an em `size` high, y down, the em from (0, 0) to
    // (size, size) with its bottom edge on the baseline. `axes` holds a value
    // by axis tag, such as { FILL: 1, wght: 400 }.
    Q_INVOKABLE SymbolsOutline outline(const QString &family, const QString &name,
                                       const QVariantMap &axes, qreal size);

private:
    rust::Box<rustside::Symbols> m_rustSide;
};

// -- SysInfo --

class SysInfo : public QObject {
    Q_OBJECT
    QML_ELEMENT

    // The ID in os-release, such as "arch"; empty when unknown.
    Q_PROPERTY(QString productType READ productType CONSTANT)
    Q_PROPERTY(QString machineHostName READ machineHostName CONSTANT)

public:
    explicit SysInfo(QObject *parent = nullptr);

    QString productType() const;
    QString machineHostName() const;
};

// -- Toml --

// value is set only if ok; lines gives each key's line by its dotted path.
// Lines count from 1, and errorLine is 0 if ok.
class TomlRead {
    Q_GADGET
    QML_VALUE_TYPE(tomlRead)
    Q_PROPERTY(bool ok MEMBER ok CONSTANT)
    Q_PROPERTY(QVariant value MEMBER value CONSTANT)
    Q_PROPERTY(QVariantMap lines MEMBER lines CONSTANT)
    Q_PROPERTY(qint64 errorLine MEMBER errorLine CONSTANT)
    Q_PROPERTY(QString reason MEMBER reason CONSTANT)

public:
    bool ok = false;
    QVariant value;
    QVariantMap lines;
    qint64 errorLine = 0;
    QString reason;
};

class Toml : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit Toml(QObject *parent = nullptr);

    Q_INVOKABLE TomlRead read(const QString &text) const;
};

// --- PLUGIN ---

class LonerismPlugin : public QQmlEngineExtensionPlugin {
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlEngineExtensionInterface_iid)

public:
    explicit LonerismPlugin(QObject *parent = nullptr);
};
