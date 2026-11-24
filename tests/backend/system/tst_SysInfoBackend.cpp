#include "SysInfoBackend.h"

#include <QSysInfo>
#include <QTest>

class SysInfoBackendTest : public QObject {
    Q_OBJECT

private slots:
    void readsQSysInfo()
    {
        const SysInfoBackend backend;

        QCOMPARE(backend.productType(), QSysInfo::productType());
        QCOMPARE(backend.machineHostName(), QSysInfo::machineHostName());
    }
};

QTEST_GUILESS_MAIN(SysInfoBackendTest)
#include "tst_SysInfoBackend.moc"
