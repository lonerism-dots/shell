#include "SysInfoBackend.h"

#include <QSysInfo>

SysInfoBackend::SysInfoBackend(QObject *parent) : QObject(parent) { }

QString SysInfoBackend::productType() const
{
    return QSysInfo::productType();
}

QString SysInfoBackend::machineHostName() const
{
    return QSysInfo::machineHostName();
}
