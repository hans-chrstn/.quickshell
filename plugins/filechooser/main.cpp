#include "filechooser.hpp"
#include "portaldialogs.hpp"
#include "print.hpp"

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
    PortalDialogBroker dialogs(bus, &backend);
    AppChooserAdaptor appChooser(&dialogs, &backend);
    AccessAdaptor access(&dialogs, &backend);
    WallpaperAdaptor wallpaper(&dialogs, &backend);
    AccountAdaptor account(&dialogs, &backend);
    DynamicLauncherAdaptor dynamicLauncher(&dialogs, &backend);
    PrintAdaptor print(&dialogs, &backend);
    if (!bus.registerObject("/org/freedesktop/portal/desktop", &backend,
                            QDBusConnection::ExportAllSlots | QDBusConnection::ExportAllProperties |
                                QDBusConnection::ExportAdaptors)) {
        qCritical() << "Cannot register FileChooser object:" << bus.lastError();
        return 1;
    }
    const QString service =
        qEnvironmentVariable("QS_PORTAL_BACKEND_BUS_NAME", "org.freedesktop.impl.portal.desktop.inspire");
    if (!bus.registerService(service)) {
        qCritical() << "Cannot register FileChooser service:" << bus.lastError();
        return 1;
    }
    return app.exec();
}
