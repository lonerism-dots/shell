#include "Json.h"

#include <QJsonDocument>
#include <QJsonParseError>

Json::Json(QObject *parent) : QObject(parent) { }

QVariantMap Json::read(const QString &text) const
{
    const QByteArray bytes = text.toUtf8();
    QJsonParseError error;
    const QJsonDocument document = QJsonDocument::fromJson(bytes, &error);
    if (error.error != QJsonParseError::NoError) {
        return {
            { QStringLiteral("ok"), false },
            { QStringLiteral("value"), QVariant() },
            // The offset of an error is in bytes of the text.
            { QStringLiteral("errorLine"),
              int(bytes.first(qMin(qsizetype(error.offset), bytes.size())).count('\n')) + 1 },
            { QStringLiteral("reason"), error.errorString() },
        };
    }
    return {
        { QStringLiteral("ok"), true },
        { QStringLiteral("value"), document.toVariant() },
        { QStringLiteral("errorLine"), 0 },
        { QStringLiteral("reason"), QString() },
    };
}
