#pragma once

#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusContext>
#include <QDBusMessage>
#include <QDBusObjectPath>
#include <QHash>
#include <QJsonObject>
#include <QLocalSocket>
#include <QObject>
#include <QTimer>
#include <QVariantMap>

struct PortalFilterPattern {
    uint type = 0;
    QString value;
};

struct PortalFilter {
    QString name;
    QList<PortalFilterPattern> patterns;
};

struct PortalChoiceItem {
    QString id;
    QString label;
};

struct PortalChoice {
    QString id;
    QString label;
    QList<PortalChoiceItem> items;
    QString selected;
};

struct PortalChoiceResult {
    QString id;
    QString selected;
};

Q_DECLARE_METATYPE(PortalFilterPattern)
Q_DECLARE_METATYPE(PortalFilter)
Q_DECLARE_METATYPE(PortalChoiceItem)
Q_DECLARE_METATYPE(PortalChoice)
Q_DECLARE_METATYPE(PortalChoiceResult)

QDBusArgument &operator<<(QDBusArgument &argument, const PortalChoiceItem &value);
const QDBusArgument &operator>>(const QDBusArgument &argument, PortalChoiceItem &value);
QDBusArgument &operator<<(QDBusArgument &argument, const PortalChoice &value);
const QDBusArgument &operator>>(const QDBusArgument &argument, PortalChoice &value);
QDBusArgument &operator<<(QDBusArgument &argument, const PortalChoiceResult &value);
const QDBusArgument &operator>>(const QDBusArgument &argument, PortalChoiceResult &value);

class PortalRequest : public QObject {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.impl.portal.Request")
    Q_PROPERTY(uint version READ version CONSTANT)

  public:
    explicit PortalRequest(QObject *parent = nullptr);
    uint version() const;

  public slots:
    void Close();

  signals:
    void Created();
    void closeRequested();
};

class FileChooserBackend : public QObject, protected QDBusContext {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.impl.portal.FileChooser")

  public:
    explicit FileChooserBackend(QDBusConnection bus, QObject *parent = nullptr);

  public slots:
    void OpenFile(const QDBusObjectPath &handle, const QString &appId, const QString &parentWindow,
                  const QString &title, const QVariantMap &options, uint &response, QVariantMap &results);
    void SaveFile(const QDBusObjectPath &handle, const QString &appId, const QString &parentWindow,
                  const QString &title, const QVariantMap &options, uint &response, QVariantMap &results);
    void SaveFiles(const QDBusObjectPath &handle, const QString &appId, const QString &parentWindow,
                   const QString &title, const QVariantMap &options, uint &response, QVariantMap &results);

  private:
    struct Pending {
        QDBusMessage message;
        QLocalSocket *socket = nullptr;
        PortalRequest *request = nullptr;
        QTimer *timeout = nullptr;
        QByteArray buffer;
        QString mode;
        QList<PortalFilter> filters;
        QList<PortalChoice> choices;
        QStringList files;
        bool delegated = false;
    };

    void begin(const QString &mode, const QDBusObjectPath &handle, const QString &appId, const QString &title,
               const QVariantMap &options);
    void finish(const QString &path, uint response, const QJsonObject &selection = {});
    void delegateToGtk(const QString &path);
    void release(const QString &path, Pending *pending);
    void consume(const QString &path);
    QJsonObject requestData(const QString &mode, const QString &appId, const QString &title, const QVariantMap &options,
                            Pending &pending) const;

    QDBusConnection m_bus;
    QHash<QString, Pending *> m_pending;
};
