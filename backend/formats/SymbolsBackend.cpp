#include "SymbolsBackend.h"

#include <QFont>
#include <QPainterPath>
#include <QRawFont>

#include <hb.h>

#include <optional>
#include <vector>

struct SymbolsBackend::Face {
    QRawFont tables;
    hb_face_t *hbFace = nullptr;
    hb_font_t *hbFont = nullptr;

    ~Face()
    {
        hb_font_destroy(hbFont);
        hb_face_destroy(hbFace);
    }
};

namespace {

// HarfBuzz only picks the glyph and Qt draws it, so the outline tables, by far
// the largest, stay out of HarfBuzz.
bool isOutlineTable(hb_tag_t tag)
{
    return tag == HB_TAG('g', 'l', 'y', 'f') || tag == HB_TAG('l', 'o', 'c', 'a')
            || tag == HB_TAG('g', 'v', 'a', 'r') || tag == HB_TAG('C', 'F', 'F', ' ')
            || tag == HB_TAG('C', 'F', 'F', '2');
}

hb_blob_t *referenceTable(hb_face_t *, hb_tag_t tag, void *tables)
{
    const std::optional<QFont::Tag> name = QFont::Tag::fromValue(tag);
    if (!name || isOutlineTable(tag))
        return nullptr;
    auto *bytes = new QByteArray(static_cast<const QRawFont *>(tables)->fontTable(*name));
    if (bytes->isEmpty()) {
        delete bytes;
        return nullptr;
    }
    return hb_blob_create(bytes->constData(), unsigned(bytes->size()), HB_MEMORY_MODE_READONLY,
                          bytes, [](void *data) { delete static_cast<QByteArray *>(data); });
}

QString number(qreal value)
{
    return QString::number(value, 'f', 2);
}

} // namespace

SymbolsBackend::SymbolsBackend(QObject *parent) : QObject(parent) { }

SymbolsBackend::~SymbolsBackend() = default;

SymbolsBackend::Face *SymbolsBackend::face(const QString &family)
{
    const auto found = m_faces.find(family);
    if (found != m_faces.end())
        return found->second.get();

    const QRawFont tables = QRawFont::fromFont(QFont(family));
    // Qt gives another family's font when this one is missing.
    if (!tables.isValid() || tables.familyName().compare(family, Qt::CaseInsensitive) != 0)
        return nullptr;
    auto face = std::make_unique<Face>();
    face->tables = tables;
    face->hbFace = hb_face_create_for_tables(referenceTable, &face->tables, nullptr);
    face->hbFont = hb_font_create(face->hbFace);
    return m_faces.emplace(family, std::move(face)).first->second.get();
}

QString SymbolsBackend::outline(const QString &family, const QString &name, const QVariantMap &axes,
                                qreal size)
{
    Face *found = face(family);
    if (!found || name.isEmpty() || size <= 0)
        return { };

    const qreal unitsPerEm = found->tables.unitsPerEm();
    QFont font(family);
    // A pixel to a font unit; the path is scaled to `size` below.
    font.setPixelSize(qRound(unitsPerEm));
    font.setHintingPreference(QFont::PreferNoHinting);
    std::vector<hb_variation_t> variations;
    variations.reserve(size_t(axes.size()));
    for (auto axis = axes.cbegin(); axis != axes.cend(); ++axis) {
        // fromString warns about a tag of another length without naming it.
        const std::optional<QFont::Tag> tag =
                axis.key().size() == 4 ? QFont::Tag::fromString(axis.key()) : std::nullopt;
        if (!tag) {
            warnOnce(QStringLiteral("%1 is not an axis tag").arg(axis.key()));
            return { };
        }
        const float value = axis.value().toFloat();
        font.setVariableAxis(*tag, value);
        variations.push_back({ hb_tag_t(tag->value()), value });
    }

    // #Hack(shaping): Qt's own shaping gives HarfBuzz no axes, so it misses
    // the glyphs a font's FeatureVariations swap in. Goes once Qt passes them.
    hb_font_set_variations(found->hbFont, variations.data(), unsigned(variations.size()));
    hb_buffer_t *buffer = hb_buffer_create();
    hb_buffer_add_utf16(buffer, reinterpret_cast<const uint16_t *>(name.utf16()), int(name.size()),
                        0, int(name.size()));
    hb_buffer_guess_segment_properties(buffer);
    hb_shape(found->hbFont, buffer, nullptr, 0);
    unsigned int count = 0;
    const hb_glyph_info_t *glyphs = hb_buffer_get_glyph_infos(buffer, &count);
    // Glyph 0 is the font's missing glyph.
    const quint32 glyph = count == 1 ? glyphs[0].codepoint : 0;
    hb_buffer_destroy(buffer);
    if (glyph == 0) {
        warnOnce(QStringLiteral("%1 is not one glyph in %2").arg(name, family));
        return { };
    }

    const QPainterPath path = QRawFont::fromFont(font).pathForGlyph(glyph);
    const qreal scale = size / unitsPerEm;
    QString svg;
    for (int i = 0; i < path.elementCount(); ++i) {
        const QPainterPath::Element element = path.elementAt(i);
        switch (element.type) {
        case QPainterPath::MoveToElement:
            svg += QLatin1Char('M');
            break;
        case QPainterPath::LineToElement:
            svg += QLatin1Char('L');
            break;
        case QPainterPath::CurveToElement:
            svg += QLatin1Char('C');
            break;
        case QPainterPath::CurveToDataElement:
            break;
        }
        svg += number(element.x * scale) + QLatin1Char(' ')
                + number((element.y + unitsPerEm) * scale) + QLatin1Char(' ');
    }
    return svg;
}

void SymbolsBackend::warnOnce(const QString &message)
{
    if (m_warned.contains(message))
        return;
    m_warned.insert(message);
    qWarning().noquote() << "SymbolsBackend:" << message;
}
