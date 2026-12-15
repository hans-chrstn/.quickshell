#pragma once

#include "filechooser.hpp"

#include <QDBusAbstractAdaptor>
#include <QDBusContext>
#include <QHash>
#include <QJsonObject>
#include <QVariantMap>

#include <functional>

class PortalDialogBroker : public QObject {
    Q_OBJECT

  public:
    explicit PortalDialogBroker(QDBusConnection bus, QObject *parent = nullptr);
    void begin(const QString &kind, const QDBusMessage &message, const QDBusObjectPath &handle, const QString &appId,
               const QJsonObject &data, const QList<PortalChoice> &choices = {}, const QStringList &apps = {},
               const QString &copiedWallpaper = {}, const QVariant &launcherIcon = {},
               std::function<void(uint, const QJsonObject &, const QDBusMessage &)> completion = {});
    void updateChoices(const QString &path, const QStringList &apps);

  private:
    struct Pending {
        QDBusMessage message;
        QLocalSocket *socket = nullptr;
        PortalRequest *request = nullptr;
        QTimer *timeout = nullptr;
        QByteArray buffer;
        QString kind;
        QStringList apps;
        QList<PortalChoice> choices;
        QString wallpaper;
        QVariant launcherIcon;
        std::function<void(uint, const QJsonObject &, const QDBusMessage &)> completion;
        bool delegated = false;
        bool connected = false;
        QJsonObject data;
    };

    void finish(const QString &path, uint response, const QJsonObject &reply = {});
    void consume(const QString &path);
    void fallback(const QString &path);
    void release(const QString &path, Pending *pending, bool approved);

    QDBusConnection m_bus;
    QHash<QString, Pending *> m_pending;
};

class AppChooserAdaptor : public QDBusAbstractAdaptor {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.impl.portal.AppChooser")
    Q_PROPERTY(uint version READ version CONSTANT)

  public:
    explicit AppChooserAdaptor(PortalDialogBroker *broker, QObject *parent);
    uint version() const;

  public slots:
    void ChooseApplication(const QDBusObjectPath &handle, const QString &appId, const QString &parentWindow,
                           const QStringList &choices, const QVariantMap &options, const QDBusMessage &message,
                           uint &response, QVariantMap &results);
    void UpdateChoices(const QDBusObjectPath &handle, const QStringList &choices);

  private:
    PortalDialogBroker *m_broker;
};

class AccessAdaptor : public QDBusAbstractAdaptor {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.impl.portal.Access")
    Q_PROPERTY(uint version READ version CONSTANT)

  public:
    explicit AccessAdaptor(PortalDialogBroker *broker, QObject *parent);
    uint version() const;

  public slots:
    void AccessDialog(const QDBusObjectPath &handle, const QString &appId, const QString &parentWindow,
                      const QString &title, const QString &subtitle, const QString &body, const QVariantMap &options,
                      const QDBusMessage &message, uint &response, QVariantMap &results);

  private:
    PortalDialogBroker *m_broker;
};

class WallpaperAdaptor : public QDBusAbstractAdaptor {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.impl.portal.Wallpaper")
    Q_PROPERTY(uint version READ version CONSTANT)

  public:
    explicit WallpaperAdaptor(PortalDialogBroker *broker, QObject *parent);
    uint version() const;

  public slots:
    void SetWallpaperURI(const QDBusObjectPath &handle, const QString &appId, const QString &parentWindow,
                         const QString &uri, const QVariantMap &options, const QDBusMessage &message, uint &response);

  private:
    PortalDialogBroker *m_broker;
};

class AccountAdaptor : public QDBusAbstractAdaptor {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.impl.portal.Account")
    Q_PROPERTY(uint version READ version CONSTANT)

  public:
    explicit AccountAdaptor(PortalDialogBroker *broker, QObject *parent);
    uint version() const;

  public slots:
    void GetUserInformation(const QDBusObjectPath &handle, const QString &appId, const QString &parentWindow,
                            const QVariantMap &options, const QDBusMessage &message, uint &response,
                            QVariantMap &results);

  private:
    PortalDialogBroker *m_broker;
};

class DynamicLauncherAdaptor : public QDBusAbstractAdaptor {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.impl.portal.DynamicLauncher")
    Q_PROPERTY(uint version READ version CONSTANT)
    Q_PROPERTY(uint SupportedLauncherTypes READ supportedLauncherTypes CONSTANT)

  public:
    explicit DynamicLauncherAdaptor(PortalDialogBroker *broker, QObject *parent);
    uint version() const;
    uint supportedLauncherTypes() const;

  public slots:
    void PrepareInstall(const QDBusObjectPath &handle, const QString &appId, const QString &parentWindow,
                        const QString &name, const QDBusVariant &icon, const QVariantMap &options,
                        const QDBusMessage &message, uint &response, QVariantMap &results);
    uint RequestInstallToken(const QString &appId, const QVariantMap &options);

  private:
    PortalDialogBroker *m_broker;
};
