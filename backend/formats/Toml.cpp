#include "Toml.h"

#include <toml++/toml.hpp>

#include <QVariantList>

#include <sstream>
#include <string>

namespace {

QVariant fromNode(const toml::node &node);

QString fromStdString(std::string_view text)
{
    return QString::fromUtf8(text.data(), qsizetype(text.size()));
}

template <typename Value>
QString written(const Value &value)
{
    std::ostringstream stream;
    stream << value;
    return QString::fromStdString(stream.str());
}

QVariantMap fromTable(const toml::table &table)
{
    QVariantMap map;
    for (const auto &entry : table)
        map.insert(fromStdString(entry.first.str()), fromNode(entry.second));
    return map;
}

QVariantList fromArray(const toml::array &array)
{
    QVariantList list;
    list.reserve(qsizetype(array.size()));
    for (const auto &value : array)
        list.append(fromNode(value));
    return list;
}

QVariant fromNode(const toml::node &node)
{
    switch (node.type()) {
    case toml::node_type::table:
        return fromTable(*node.as_table());
    case toml::node_type::array:
        return fromArray(*node.as_array());
    case toml::node_type::string:
        return fromStdString(node.as_string()->get());
    case toml::node_type::integer:
        return qint64(node.as_integer()->get());
    case toml::node_type::floating_point:
        return node.as_floating_point()->get();
    case toml::node_type::boolean:
        return node.as_boolean()->get();
    case toml::node_type::date:
        return written(node.as_date()->get());
    case toml::node_type::time:
        return written(node.as_time()->get());
    case toml::node_type::date_time:
        return written(node.as_date_time()->get());
    default:
        return { };
    }
}

void collectLines(QHash<QString, int> &lines, const toml::table &table, const QString &path)
{
    for (const auto &entry : table) {
        const QString name = fromStdString(entry.first.str());
        const QString childPath = path.isEmpty() ? name : path + QLatin1Char('.') + name;
        lines.insert(childPath, int(entry.first.source().begin.line));
        if (const toml::table *child = entry.second.as_table())
            collectLines(lines, *child, childPath);
    }
}

} // namespace

Toml::Toml(QObject *parent) : QObject(parent) { }

Toml::Document Toml::parse(const QString &text)
{
    Document document;

    // The packaged toml++ is built with exceptions, so a malformed file
    // arrives as one.
    try {
        const toml::table table = toml::parse(text.toStdString());
        document.ok = true;
        document.value = fromTable(table);
        collectLines(document.lines, table, QString());
    } catch (const toml::parse_error &failure) {
        document.errorLine = int(failure.source().begin.line);
        document.reason = fromStdString(failure.description());
    }

    return document;
}

QVariantMap Toml::read(const QString &text) const
{
    const Document document = parse(text);
    QVariantMap lines;
    for (auto line = document.lines.constBegin(); line != document.lines.constEnd(); ++line)
        lines.insert(line.key(), line.value());
    return {
        { QStringLiteral("ok"), document.ok },
        { QStringLiteral("value"), document.value },
        { QStringLiteral("lines"), lines },
        { QStringLiteral("errorLine"), document.errorLine },
        { QStringLiteral("reason"), document.reason },
    };
}
