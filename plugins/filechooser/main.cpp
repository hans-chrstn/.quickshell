#include "filechooser.hpp"

#include <QCoreApplication>
#include <QDBusConnection>
#include <QDBusError>
#include <QDebug>

int main(int argc, char **argv) {
    QCoreApplication app(argc, argv);
    auto bus = QDBusConnection::sessionBus();
    if (!bus.isConnected()) {
        qCritical() << "Session D-Bus unavailable";
        return 1;
    }

    FileChooserBackend backend(bus);
    if (!bus.registerObject("/org/freedesktop/portal/desktop", &backend,
                            QDBusConnection::ExportAllSlots | QDBusConnection::ExportAllProperties)) {
        qCritical() << "Cannot register FileChooser object:" << bus.lastError();
        return 1;
    }
    if (!bus.registerService("org.freedesktop.impl.portal.desktop.inspire")) {
        qCritical() << "Cannot register FileChooser service:" << bus.lastError();
        return 1;
    }
    return app.exec();
}
