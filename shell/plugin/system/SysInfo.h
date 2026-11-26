#pragma once

#include <QObject>
#include <QString>
#include <QtQmlIntegration>

class SysInfo : public QObject {
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QString productType READ productType CONSTANT)
    Q_PROPERTY(QString machineHostName READ machineHostName CONSTANT)

public:
    explicit SysInfo(QObject *parent = nullptr);

    QString productType() const;
    QString machineHostName() const;
};
