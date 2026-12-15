#pragma once

#include "portaldialogs.hpp"

#include <QDBusUnixFileDescriptor>
#include <QDateTime>
#include <QHash>

class PrintAdaptor : public QDBusAbstractAdaptor {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.impl.portal.Print")
    Q_PROPERTY(uint version READ version CONSTANT)

  public:
    explicit PrintAdaptor(PortalDialogBroker *broker, QObject *parent);
    uint version() const;

  public slots:
    void PreparePrint(const QDBusObjectPath &handle, const QString &appId, const QString &parentWindow,
                      const QString &title, const QVariantMap &settings, const QVariantMap &pageSetup,
                      const QVariantMap &options, const QDBusMessage &message, uint &response, QVariantMap &results);
    void Print(const QDBusObjectPath &handle, const QString &appId, const QString &parentWindow, const QString &title,
               const QDBusUnixFileDescriptor &fd, const QVariantMap &options, const QDBusMessage &message,
               uint &response, QVariantMap &results);

  private:
    struct Prepared {
        QString appId;
        QVariantMap settings;
        QVariantMap pageSetup;
        QDateTime expiry;
    };

    QJsonObject requestData(const QString &appId, const QString &title, const QVariantMap &settings,
                            const QVariantMap &options) const;
    QVariantMap selectedSettings(const QJsonObject &reply, const QVariantMap &initial) const;
    void submit(const QDBusMessage &message, const QDBusUnixFileDescriptor &fd, const QVariantMap &settings);

    PortalDialogBroker *m_broker;
    QHash<uint, Prepared> m_prepared;
};
