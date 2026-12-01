#include "Bridge.h"

#include "lonerism-plugin/src/bridge.rs.h"

#include <QByteArray>
#include <QMetaObject>

#include <memory>
#include <utility>

// --- VALUES ---

namespace {

QString fromRustStr(rust::Str text)
{
    return QString::fromUtf8(text.data(), qsizetype(text.size()));
}

template <typename Texts>
QStringList fromRustStrings(const Texts &texts)
{
    QStringList list;
    list.reserve(qsizetype(texts.size()));
    for (const rust::String &text : texts)
        list.append(fromRustStr(text));
    return list;
}

rust::String toRustString(const QString &text)
{
    const QByteArray utf8 = text.toUtf8();
    return rust::String(utf8.constData(), std::size_t(utf8.size()));
}

rust::Vec<rust::String> toRustStrings(const QStringList &texts)
{
    rust::Vec<rust::String> list;
    list.reserve(std::size_t(texts.size()));
    for (const QString &text : texts)
        list.push_back(toRustString(text));
    return list;
}

} // namespace

void VariantWriter::append(bool value)
{
    add(value);
}

void VariantWriter::append(std::int64_t value)
{
    add(qint64(value));
}

void VariantWriter::append(double value)
{
    add(value);
}

void VariantWriter::append(rust::Str value)
{
    add(fromRustStr(value));
}

void VariantWriter::appendNull()
{
    add(QVariant::fromValue(nullptr));
}

void VariantWriter::startArray(std::size_t count)
{
    Container container;
    container.array.reserve(qsizetype(count));
    m_open.append(std::move(container));
}

void VariantWriter::endArray()
{
    add(m_open.takeLast().array);
}

void VariantWriter::startMap()
{
    Container container;
    container.isMap = true;
    m_open.append(std::move(container));
}

void VariantWriter::endMap()
{
    add(m_open.takeLast().map);
}

void VariantWriter::clear()
{
    m_open.clear();
    m_value.clear();
}

QVariant VariantWriter::take()
{
    return std::exchange(m_value, QVariant());
}

void VariantWriter::add(QVariant value)
{
    if (m_open.isEmpty()) {
        m_value = std::move(value);
        return;
    }
    Container &container = m_open.last();
    if (!container.isMap) {
        container.array.append(std::move(value));
    } else if (container.key) {
        container.map.insert(*container.key, std::move(value));
        container.key.reset();
    } else {
        container.key = value.toString();
    }
}

// --- QML TYPES ---

// -- Compositor --

CompositorSink::CompositorSink(Compositor *face) : m_face(face) { }

void CompositorSink::hyprlandDirectoryChanged() const
{
    QMetaObject::invokeMethod(
            m_face, [face = m_face] { emit face->hyprlandDirectoryChanged(); },
            Qt::QueuedConnection);
}

void CompositorSink::nameChanged() const
{
    QMetaObject::invokeMethod(
            m_face, [face = m_face] { emit face->nameChanged(); }, Qt::QueuedConnection);
}

void CompositorSink::optionsChanged() const
{
    QMetaObject::invokeMethod(
            m_face, [face = m_face] { emit face->optionsChanged(); }, Qt::QueuedConnection);
}

void CompositorSink::keyboardLayoutsChanged() const
{
    QMetaObject::invokeMethod(
            m_face, [face = m_face] { emit face->keyboardLayoutsChanged(); }, Qt::QueuedConnection);
}

Compositor::Compositor(QObject *parent)
    : QObject(parent),
      m_rustSide(rustside::Compositor::create(std::make_unique<CompositorSink>(this)))
{
}

// m_rustSide stops its threads first; ~QObject then drops queued signals.
Compositor::~Compositor() = default;

QString Compositor::hyprlandDirectory() const
{
    return fromRustStr(m_rustSide->hyprlandDirectory());
}

void Compositor::setHyprlandDirectory(const QString &directory)
{
    m_rustSide->setHyprlandDirectory(toRustString(directory));
}

QString Compositor::name() const
{
    return fromRustStr(m_rustSide->name());
}

int Compositor::windowRadius() const
{
    return m_rustSide->options().radius;
}

qreal Compositor::windowRoundingPower() const
{
    return m_rustSide->options().roundingPower;
}

int Compositor::outerGapTop() const
{
    return m_rustSide->options().gapTop;
}

int Compositor::outerGapRight() const
{
    return m_rustSide->options().gapRight;
}

int Compositor::outerGapBottom() const
{
    return m_rustSide->options().gapBottom;
}

int Compositor::outerGapLeft() const
{
    return m_rustSide->options().gapLeft;
}

int Compositor::windowBorderSize() const
{
    return m_rustSide->options().borderSize;
}

QStringList Compositor::keyboardLayouts() const
{
    return fromRustStrings(m_rustSide->keyboardLayouts().codes);
}

int Compositor::keyboardLayoutIndex() const
{
    return m_rustSide->keyboardLayouts().activeIndex;
}

void Compositor::nextKeyboardLayout()
{
    m_rustSide->nextKeyboardLayout();
}

void Compositor::setLayerBlur(const QString &layerNamespace, bool blur, qreal ignoreAlpha)
{
    m_rustSide->setLayerBlur(toRustString(layerNamespace), blur, ignoreAlpha);
}

// -- FileSystem --

FileSystemSink::FileSystemSink(FileSystem *face) : m_face(face) { }

void FileSystemSink::changed(rust::Str key, rust::Slice<const rust::String> paths) const
{
    QMetaObject::invokeMethod(
            m_face,
            [face = m_face, key = fromRustStr(key), changedPaths = fromRustStrings(paths)] {
                emit face->changed(key, changedPaths);
            },
            Qt::QueuedConnection);
}

FileSystem::FileSystem(QObject *parent)
    : QObject(parent),
      m_rustSide(rustside::FileSystem::create(std::make_unique<FileSystemSink>(this)))
{
}

// m_rustSide stops the watch thread first; ~QObject then drops queued changes.
FileSystem::~FileSystem() = default;

QStringList FileSystem::directories(const QString &path) const
{
    return fromRustStrings(rustside::FileSystem::directories(toRustString(path)));
}

QStringList FileSystem::files(const QString &path) const
{
    return fromRustStrings(rustside::FileSystem::files(toRustString(path)));
}

FileSystemRead FileSystem::read(const QString &path) const
{
    const rustside::FileSystemRead read = rustside::FileSystem::read(toRustString(path));
    return {
        .ok = read.ok,
        .missing = read.missing,
        .text = fromRustStr(read.text),
        .reason = fromRustStr(read.reason),
    };
}

FileSystemWrite FileSystem::write(const QString &path, const QString &text) const
{
    const rustside::FileSystemWrite write =
            rustside::FileSystem::write(toRustString(path), toRustString(text));
    return {
        .ok = write.ok,
        .reason = fromRustStr(write.reason),
    };
}

bool FileSystem::remove(const QString &path) const
{
    return rustside::FileSystem::remove(toRustString(path));
}

bool FileSystem::rename(const QString &path, const QString &newPath) const
{
    return rustside::FileSystem::rename(toRustString(path), toRustString(newPath));
}

bool FileSystem::removeDirectory(const QString &path) const
{
    return rustside::FileSystem::removeDirectory(toRustString(path));
}

bool FileSystem::isFile(const QString &path) const
{
    return rustside::FileSystem::isFile(toRustString(path));
}

void FileSystem::watch(const QString &key, const QStringList &paths, bool compareContent)
{
    m_rustSide->watch(toRustString(key), toRustStrings(paths), compareContent);
}

void FileSystem::unwatch(const QString &key)
{
    m_rustSide->unwatch(toRustString(key));
}

// -- Json --

Json::Json(QObject *parent) : QObject(parent) { }

JsonRead Json::read(const QString &text) const
{
    VariantWriter value;
    const rustside::JsonRead read = rustside::Json::read(toRustString(text), value);
    return {
        .ok = read.ok,
        .value = value.take(),
        .errorLine = qint64(read.errorLine),
        .reason = fromRustStr(read.reason),
    };
}

// -- Symbols --

Symbols::Symbols(QObject *parent) : QObject(parent), m_rustSide(rustside::Symbols::create()) { }

Symbols::~Symbols() = default;

SymbolsOutline Symbols::outline(const QString &family, const QString &name, const QVariantMap &axes,
                                qreal size)
{
    rust::Vec<rustside::SymbolsAxis> rustAxes;
    rustAxes.reserve(std::size_t(axes.size()));
    for (auto axis = axes.cbegin(); axis != axes.cend(); ++axis)
        rustAxes.push_back({ .tag = toRustString(axis.key()), .value = axis.value().toDouble() });
    const rustside::SymbolsOutline outline = m_rustSide->outline(
            toRustString(family), toRustString(name), std::move(rustAxes), size);
    return {
        .ok = outline.ok,
        .missing = outline.missing,
        .path = fromRustStr(outline.path),
        .reason = fromRustStr(outline.reason),
    };
}

// -- SysInfo --

SysInfo::SysInfo(QObject *parent) : QObject(parent) { }

QString SysInfo::productType() const
{
    return fromRustStr(rustside::SysInfo::productType());
}

QString SysInfo::machineHostName() const
{
    return fromRustStr(rustside::SysInfo::machineHostName());
}

// -- Toml --

Toml::Toml(QObject *parent) : QObject(parent) { }

TomlRead Toml::read(const QString &text) const
{
    VariantWriter value;
    const rustside::TomlRead read = rustside::Toml::read(toRustString(text), value);
    QVariantMap lines;
    for (const rustside::TomlKeyLine &keyLine : read.lines)
        lines.insert(fromRustStr(keyLine.key), qint64(keyLine.line));
    return {
        .ok = read.ok,
        .value = value.take(),
        .lines = lines,
        .errorLine = qint64(read.errorLine),
        .reason = fromRustStr(read.reason),
    };
}

// --- PLUGIN ---

// Generated by qmltyperegistrar.
void qml_register_types_Lonerism();

LonerismPlugin::LonerismPlugin(QObject *parent) : QQmlEngineExtensionPlugin(parent)
{
    // Keeps the registration in the link, as Qt's QT_KEEP_SYMBOL does.
    volatile auto registration = &qml_register_types_Lonerism;
    Q_UNUSED(registration)
}
