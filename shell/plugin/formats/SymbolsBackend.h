#pragma once

#include <QObject>
#include <QSet>
#include <QString>
#include <QVariantMap>
#include <QtQmlIntegration>

#include <memory>
#include <unordered_map>

// The icons of a symbol font, such as Material Symbols: the glyph an icon's
// name shapes to at the font's variable axes, drawn as an SVG path.
class SymbolsBackend : public QObject {
    Q_OBJECT
    QML_ELEMENT

public:
    explicit SymbolsBackend(QObject *parent = nullptr);
    ~SymbolsBackend() override;

    // In pixels of an em `size` high, y down, the em from (0, 0) to
    // (size, size) with its bottom edge on the baseline. `axes` holds a value
    // by axis tag, such as { FILL: 1, wght: 400 }. Empty when `family` is not
    // installed, an axis tag is not four letters or `name` does not shape to
    // one glyph.
    Q_INVOKABLE QString outline(const QString &family, const QString &name, const QVariantMap &axes,
                                qreal size);

private:
    struct Face;

    Face *face(const QString &family);
    void warnOnce(const QString &message);

    std::unordered_map<QString, std::unique_ptr<Face>> m_faces;
    QSet<QString> m_warned;
};
