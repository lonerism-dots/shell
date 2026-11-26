#include "SysInfo.h"

#include <QSysInfo>

SysInfo::SysInfo(QObject *parent) : QObject(parent) { }

QString SysInfo::productType() const
{
    return QSysInfo::productType();
}

QString SysInfo::machineHostName() const
{
    return QSysInfo::machineHostName();
}
