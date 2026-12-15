#include "portaldialogs.hpp"

#include <QDBusArgument>
#include <QDBusPendingCallWatcher>
#include <QDBusVariant>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QMimeDatabase>
#include <QStandardPaths>
#include <QUrl>
#include <QUuid>

#include <pwd.h>
#include <unistd.h>

#include <algorithm>

namespace {
QVariant valueOf(const QVariantMap &options, const QString &key) {
    const QVariant value = options.value(key);
    return value.metaType() == QMetaType::fromType<QDBusVariant>() ? value.value<QDBusVariant>().variant() : value;
}

template <typename T> T optionOf(const QVariantMap &options, const QString &key) {
    const QVariant value = valueOf(options, key);
    return value.metaType() == QMetaType::fromType<QDBusArgument>() ? qdbus_cast<T>(value.value<QDBusArgument>())
                                                                    : value.value<T>();
}

QString labelOf(const QString &value) {
    return value.left(160);
}

QJsonArray appArray(const QStringList &choices) {
    QJsonArray apps;
    for (const auto &choice : choices.mid(0, 128))
        apps.append(choice.left(255));
    return apps;
}

QJsonArray choiceArray(const QList<PortalChoice> &choices) {
    QJsonArray result;
    for (const auto &choice : choices.mid(0, 16)) {
        QJsonArray items;
        for (const auto &item : choice.items.mid(0, 32))
            items.append(QJsonObject{{"id", item.id.left(128)}, {"label", item.label.left(160)}});
        result.append(QJsonObject{{"id", choice.id.left(128)},
                                  {"label", choice.label.left(160)},
                                  {"items", items},
                                  {"selected", choice.selected.left(128)}});
    }
    return result;
}

QString launcherIconSource(const QDBusVariant &icon) {
    QVariant value = icon.variant();
    while (true) {
        if (value.metaType() == QMetaType::fromType<QDBusVariant>()) {
            value = value.value<QDBusVariant>().variant();
            continue;
        }
        if (value.metaType() == QMetaType::fromType<QDBusArgument>()) {
            const QDBusArgument nested = value.value<QDBusArgument>();
            if (nested.currentType() == QDBusArgument::VariantType) {
                QDBusVariant wrapped;
                nested >> wrapped;
                value = wrapped.variant();
                continue;
            }
        }
        break;
    }
    if (value.metaType() != QMetaType::fromType<QDBusArgument>())
        return {};
    const QDBusArgument argument = value.value<QDBusArgument>();
    QString kind;
    QDBusVariant payload;
    argument.beginStructure();
    argument >> kind >> payload;
    argument.endStructure();
    QVariant content = payload.variant();
    while (content.metaType() == QMetaType::fromType<QDBusVariant>())
        content = content.value<QDBusVariant>().variant();
    if (kind == "themed") {
        const QStringList names = content.metaType() == QMetaType::fromType<QDBusArgument>()
                                      ? qdbus_cast<QStringList>(content.value<QDBusArgument>())
                                      : content.toStringList();
        return names.value(0).left(160);
    }
    if (kind != "bytes")
        return {};
    const QByteArray bytes = content.metaType() == QMetaType::fromType<QDBusArgument>()
                                 ? qdbus_cast<QByteArray>(content.value<QDBusArgument>())
                                 : content.toByteArray();
    if (bytes.isEmpty() || bytes.size() > 256 * 1024)
        return {};
    QMimeDatabase mime;
    const QString type = mime.mimeTypeForData(bytes).name();
    if (type != "image/png" && type != "image/jpeg" && type != "image/webp")
        return {};
    return QStringLiteral("data:") + type + QStringLiteral(";base64,") + QString::fromLatin1(bytes.toBase64());
}

QString copyWallpaper(const QString &uri) {
    const QUrl url(uri);
    if (!url.isValid() || !url.isLocalFile())
        return {};
    const QFileInfo source(url.toLocalFile());
    if (!source.isFile() || source.size() <= 0 || source.size() > 100 * 1024 * 1024)
        return {};
    QMimeDatabase mime;
    if (!mime.mimeTypeForFile(source, QMimeDatabase::MatchContent).name().startsWith("image/"))
        return {};
    const QString folder = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) +
                           QStringLiteral("/inspire/wallpapers/portal");
    if (!QDir().mkpath(folder))
        return {};
    const QString extension = source.suffix().left(12).toLower();
    const QString path = folder + '/' + QUuid::createUuid().toString(QUuid::WithoutBraces) +
                         (extension.isEmpty() ? QString() : '.' + extension);
    return QFile::copy(source.absoluteFilePath(), path) ? path : QString();
}
}

PortalDialogBroker::PortalDialogBroker(QDBusConnection bus, QObject *parent) : QObject(parent), m_bus(std::move(bus)) {}

void PortalDialogBroker::begin(const QString &kind, const QDBusMessage &message, const QDBusObjectPath &handle,
                               const QString &appId, const QJsonObject &data, const QList<PortalChoice> &choices,
                               const QStringList &apps, const QString &copiedWallpaper, const QVariant &launcherIcon,
                               std::function<void(uint, const QJsonObject &, const QDBusMessage &)> completion) {
    const QString path = handle.path();
    if (m_pending.contains(path)) {
        m_bus.send(message.createReply(kind == "wallpaper" ? QVariantList{2u} : QVariantList{2u, QVariantMap{}}));
        if (!copiedWallpaper.isEmpty())
            QFile::remove(copiedWallpaper);
        return;
    }
    auto *pending = new Pending;
    pending->kind = kind;
    pending->message = message;
    pending->data = data;
    pending->data.insert("kind", kind);
    pending->data.insert("appId", appId.left(160));
    pending->choices = choices;
    pending->apps = apps.mid(0, 128);
    pending->wallpaper = copiedWallpaper;
    pending->launcherIcon = launcherIcon;
    pending->completion = std::move(completion);
    pending->socket = new QLocalSocket(this);
    pending->request = new PortalRequest(this);
    pending->timeout = new QTimer(this);
    m_pending.insert(path, pending);

    if (!m_bus.registerObject(path, pending->request,
                              QDBusConnection::ExportAllSlots | QDBusConnection::ExportAllSignals |
                                  QDBusConnection::ExportAllProperties)) {
        finish(path, 2);
        return;
    }
    emit pending->request->Created();
    connect(pending->request, &PortalRequest::closeRequested, this, [this, path] {
        auto *current = m_pending.value(path, nullptr);
        if (current && current->delegated) {
            auto close = QDBusMessage::createMethodCall("org.freedesktop.impl.portal.desktop.gtk", path,
                                                        "org.freedesktop.impl.portal.Request", "Close");
            m_bus.asyncCall(close);
        }
        if (current && current->connected && !current->delegated) {
            current->socket->write("{\"event\":\"cancel\"}\n");
            current->socket->flush();
        }
        finish(path, 1);
    });
    pending->timeout->setSingleShot(true);
    pending->timeout->setInterval(300000);
    connect(pending->timeout, &QTimer::timeout, this, [this, path] {
        auto *current = m_pending.value(path, nullptr);
        if (current && current->connected && !current->delegated) {
            current->socket->write("{\"event\":\"cancel\"}\n");
            current->socket->flush();
        }
        finish(path, 2);
    });
    connect(pending->socket, &QLocalSocket::connected, this, [this, path] {
        auto *current = m_pending.value(path, nullptr);
        if (!current)
            return;
        current->connected = true;
        current->socket->write(QJsonDocument(current->data).toJson(QJsonDocument::Compact) + '\n');
        current->socket->flush();
    });
    connect(pending->socket, &QLocalSocket::readyRead, this, [this, path] { consume(path); });
    connect(pending->socket, &QLocalSocket::disconnected, this, [this, path] { fallback(path); });
    connect(pending->socket, &QLocalSocket::errorOccurred, this,
            [this, path](QLocalSocket::LocalSocketError) { fallback(path); });
    const QString socketPath = qEnvironmentVariable(
        "QS_PORTAL_DIALOG_SOCKET_PATH", qEnvironmentVariable("XDG_RUNTIME_DIR") + "/inspire-portal-dialog.sock");
    pending->socket->connectToServer(socketPath);
    pending->timeout->start();
}

void PortalDialogBroker::updateChoices(const QString &path, const QStringList &apps) {
    auto *pending = m_pending.value(path, nullptr);
    if (!pending || pending->kind != "app-chooser")
        return;
    pending->apps = apps.mid(0, 128);
    pending->data.insert("apps", appArray(pending->apps));
    if (pending->delegated) {
        auto call =
            QDBusMessage::createMethodCall("org.freedesktop.impl.portal.desktop.gtk", "/org/freedesktop/portal/desktop",
                                           "org.freedesktop.impl.portal.AppChooser", "UpdateChoices");
        call.setArguments({QVariant::fromValue(QDBusObjectPath(path)), apps});
        m_bus.asyncCall(call);
    } else if (pending->connected) {
        pending->socket->write(QJsonDocument(QJsonObject{{"event", "update"}, {"apps", appArray(pending->apps)}})
                                   .toJson(QJsonDocument::Compact) +
                               '\n');
        pending->socket->flush();
    }
}

void PortalDialogBroker::fallback(const QString &path) {
    auto *pending = m_pending.value(path, nullptr);
    if (!pending || pending->delegated)
        return;
    if (qEnvironmentVariableIsSet("QS_PORTAL_DIALOG_SOCKET_PATH")) {
        finish(path, 2);
        return;
    }
    pending->delegated = true;
    pending->socket->disconnect(this);
    const QString interface =
        QStringLiteral("org.freedesktop.impl.portal.") + (pending->kind == "app-chooser"        ? "AppChooser"
                                                          : pending->kind == "access"           ? "Access"
                                                          : pending->kind == "account"          ? "Account"
                                                          : pending->kind == "dynamic-launcher" ? "DynamicLauncher"
                                                          : pending->kind.startsWith("print-")  ? "Print"
                                                                                                : "Wallpaper");
    auto call = QDBusMessage::createMethodCall("org.freedesktop.impl.portal.desktop.gtk",
                                               "/org/freedesktop/portal/desktop", interface, pending->message.member());
    call.setArguments(pending->message.arguments());
    auto *watcher = new QDBusPendingCallWatcher(m_bus.asyncCall(call, 300000), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, path](QDBusPendingCallWatcher *completed) {
        const auto reply = completed->reply();
        completed->deleteLater();
        auto *current = m_pending.value(path, nullptr);
        if (!current)
            return;
        const int expected = current->kind == "wallpaper" ? 1 : 2;
        if (reply.type() != QDBusMessage::ReplyMessage || reply.arguments().size() != expected) {
            finish(path, 2);
            return;
        }
        m_bus.send(current->message.createReply(reply.arguments()));
        release(path, current, false);
    });
}

void PortalDialogBroker::consume(const QString &path) {
    auto *pending = m_pending.value(path, nullptr);
    if (!pending)
        return;
    pending->buffer.append(pending->socket->readAll());
    if (pending->buffer.size() > 65536) {
        finish(path, 2);
        return;
    }
    const int newline = pending->buffer.indexOf('\n');
    if (newline < 0)
        return;
    QJsonParseError error;
    const auto document = QJsonDocument::fromJson(pending->buffer.left(newline), &error);
    if (error.error != QJsonParseError::NoError || !document.isObject()) {
        finish(path, 2);
        return;
    }
    const QJsonObject reply = document.object();
    const int response = reply.value("response").toInt(2);
    finish(path, response >= 0 && response <= 2 ? static_cast<uint>(response) : 2, reply.value("results").toObject());
}

void PortalDialogBroker::finish(const QString &path, uint response, const QJsonObject &reply) {
    auto *pending = m_pending.value(path, nullptr);
    if (!pending)
        return;
    QVariantMap results;
    if (response == 0 && pending->kind == "app-chooser") {
        const QString choice = reply.value("choice").toString();
        if (pending->apps.contains(choice))
            results.insert("choice", choice);
        else
            response = 2;
    } else if (response == 0 && pending->kind == "access") {
        QList<PortalChoiceResult> chosen;
        const QJsonObject selected = reply.value("choices").toObject();
        for (const auto &choice : pending->choices) {
            QString id = selected.value(choice.id).toString(choice.selected);
            if (choice.items.isEmpty()) {
                if (id != "true" && id != "false")
                    id = choice.selected;
            } else if (std::none_of(choice.items.cbegin(), choice.items.cend(),
                                    [&id](const PortalChoiceItem &item) { return item.id == id; })) {
                id = choice.selected;
            }
            chosen.append({choice.id, id});
        }
        if (!chosen.isEmpty())
            results.insert("choices", QVariant::fromValue(chosen));
    } else if (response == 0 && pending->kind == "account") {
        results.insert("id", pending->data.value("userId").toString());
        results.insert("name", pending->data.value("userName").toString());
        const QString avatar = pending->data.value("userImage").toString();
        if (!avatar.isEmpty())
            results.insert("image", avatar);
    } else if (response == 0 && pending->kind == "dynamic-launcher") {
        const QString name = reply.value("name").toString().trimmed();
        if (name.isEmpty() || name.size() > 160 || name.contains('\n') || name.contains('\r'))
            response = 2;
        else {
            results.insert("name", name);
            results.insert("icon", pending->launcherIcon);
        }
    }
    if (pending->completion)
        pending->completion(response, reply, pending->message);
    else
        m_bus.send(pending->message.createReply(pending->kind == "wallpaper" ? QVariantList{response}
                                                                             : QVariantList{response, results}));
    release(path, pending, response == 0);
}

void PortalDialogBroker::release(const QString &path, Pending *pending, bool approved) {
    m_pending.remove(path);
    m_bus.unregisterObject(path);
    pending->socket->disconnect(this);
    auto *socket = pending->socket;
    connect(socket, &QLocalSocket::disconnected, socket, &QObject::deleteLater);
    QTimer::singleShot(2000, socket, &QObject::deleteLater);
    pending->request->deleteLater();
    pending->timeout->deleteLater();
    if (!approved && !pending->wallpaper.isEmpty())
        QFile::remove(pending->wallpaper);
    delete pending;
}

AppChooserAdaptor::AppChooserAdaptor(PortalDialogBroker *broker, QObject *parent)
    : QDBusAbstractAdaptor(parent), m_broker(broker) {}

uint AppChooserAdaptor::version() const {
    return 2;
}

void AppChooserAdaptor::ChooseApplication(const QDBusObjectPath &handle, const QString &appId,
                                          const QString &parentWindow, const QStringList &choices,
                                          const QVariantMap &options, const QDBusMessage &message, uint &response,
                                          QVariantMap &results) {
    Q_UNUSED(parentWindow)
    response = 2;
    results.clear();
    message.setDelayedReply(true);
    const QStringList allowed = choices.mid(0, 128);
    QJsonObject data{{"apps", appArray(allowed)},
                     {"lastChoice", optionOf<QString>(options, "last_choice").left(255)},
                     {"contentType", optionOf<QString>(options, "content_type").left(160)},
                     {"filename", optionOf<QString>(options, "filename").left(255)}};
    m_broker->begin("app-chooser", message, handle, appId, data, {}, allowed);
}

void AppChooserAdaptor::UpdateChoices(const QDBusObjectPath &handle, const QStringList &choices) {
    m_broker->updateChoices(handle.path(), choices);
}

AccessAdaptor::AccessAdaptor(PortalDialogBroker *broker, QObject *parent)
    : QDBusAbstractAdaptor(parent), m_broker(broker) {}

uint AccessAdaptor::version() const {
    return 1;
}

void AccessAdaptor::AccessDialog(const QDBusObjectPath &handle, const QString &appId, const QString &parentWindow,
                                 const QString &title, const QString &subtitle, const QString &body,
                                 const QVariantMap &options, const QDBusMessage &message, uint &response,
                                 QVariantMap &results) {
    Q_UNUSED(parentWindow)
    response = 2;
    results.clear();
    message.setDelayedReply(true);
    const auto choices = optionOf<QList<PortalChoice>>(options, "choices");
    QJsonObject data{{"title", labelOf(title)},
                     {"subtitle", labelOf(subtitle)},
                     {"body", body.left(1000)},
                     {"denyLabel", labelOf(optionOf<QString>(options, "deny_label"))},
                     {"grantLabel", labelOf(optionOf<QString>(options, "grant_label"))},
                     {"choices", choiceArray(choices)}};
    m_broker->begin("access", message, handle, appId, data, choices);
}

WallpaperAdaptor::WallpaperAdaptor(PortalDialogBroker *broker, QObject *parent)
    : QDBusAbstractAdaptor(parent), m_broker(broker) {}

uint WallpaperAdaptor::version() const {
    return 1;
}

void WallpaperAdaptor::SetWallpaperURI(const QDBusObjectPath &handle, const QString &appId, const QString &parentWindow,
                                       const QString &uri, const QVariantMap &options, const QDBusMessage &message,
                                       uint &response) {
    Q_UNUSED(parentWindow)
    response = 2;
    message.setDelayedReply(true);
    const QString target = optionOf<QString>(options, "set-on").isEmpty() ? QStringLiteral("background")
                                                                          : optionOf<QString>(options, "set-on");
    if (!QStringList{"background", "lockscreen", "both"}.contains(target)) {
        QDBusConnection::sessionBus().send(message.createReply(QVariantList{QVariant::fromValue(uint(2))}));
        return;
    }
    const QString path = copyWallpaper(uri);
    if (path.isEmpty()) {
        QDBusConnection::sessionBus().send(message.createReply(QVariantList{QVariant::fromValue(uint(2))}));
        return;
    }
    QJsonObject data{{"path", path}, {"target", target}, {"showPreview", optionOf<bool>(options, "show-preview")}};
    m_broker->begin("wallpaper", message, handle, appId, data, {}, {}, path);
}

AccountAdaptor::AccountAdaptor(PortalDialogBroker *broker, QObject *parent)
    : QDBusAbstractAdaptor(parent), m_broker(broker) {}

uint AccountAdaptor::version() const {
    return 1;
}

void AccountAdaptor::GetUserInformation(const QDBusObjectPath &handle, const QString &appId,
                                        const QString &parentWindow, const QVariantMap &options,
                                        const QDBusMessage &message, uint &response, QVariantMap &results) {
    Q_UNUSED(parentWindow)
    response = 2;
    results.clear();
    message.setDelayedReply(true);
    const struct passwd *user = getpwuid(getuid());
    const QString userId = user ? QString::fromLocal8Bit(user->pw_name) : qEnvironmentVariable("USER");
    const QString fullName =
        user && user->pw_gecos ? QString::fromLocal8Bit(user->pw_gecos).section(',', 0, 0) : QString();
    const QString userName = fullName.isEmpty() ? userId : fullName;
    const QString avatarPath = QDir::homePath() + "/.face";
    const QString image = QFileInfo(avatarPath).isFile() ? QUrl::fromLocalFile(avatarPath).toString() : QString();
    const QJsonObject data{{"reason", optionOf<QString>(options, "reason").left(500)},
                           {"userId", userId},
                           {"userName", userName},
                           {"userImage", image}};
    m_broker->begin("account", message, handle, appId, data);
}

DynamicLauncherAdaptor::DynamicLauncherAdaptor(PortalDialogBroker *broker, QObject *parent)
    : QDBusAbstractAdaptor(parent), m_broker(broker) {}

uint DynamicLauncherAdaptor::version() const {
    return 1;
}

uint DynamicLauncherAdaptor::supportedLauncherTypes() const {
    return 3;
}

void DynamicLauncherAdaptor::PrepareInstall(const QDBusObjectPath &handle, const QString &appId,
                                            const QString &parentWindow, const QString &name, const QDBusVariant &icon,
                                            const QVariantMap &options, const QDBusMessage &message, uint &response,
                                            QVariantMap &results) {
    Q_UNUSED(parentWindow)
    response = 2;
    results.clear();
    message.setDelayedReply(true);
    const uint type = optionOf<uint>(options, "launcher_type");
    if ((type != 0 && type != 1 && type != 2) || name.trimmed().isEmpty()) {
        QDBusConnection::sessionBus().send(message.createReply(QVariantList{2u, QVariantMap{}}));
        return;
    }
    const QJsonObject data{
        {"name", labelOf(name.trimmed())},
        {"launcherType", static_cast<int>(type == 0 ? 1 : type)},
        {"target", optionOf<QString>(options, "target").left(512)},
        {"iconSource", launcherIconSource(icon)},
        {"editableName", !options.contains("editable_name") || optionOf<bool>(options, "editable_name")}};
    m_broker->begin("dynamic-launcher", message, handle, appId, data, {}, {}, {}, QVariant::fromValue(icon));
}

uint DynamicLauncherAdaptor::RequestInstallToken(const QString &appId, const QVariantMap &options) {
    Q_UNUSED(appId)
    Q_UNUSED(options)
    return 2;
}
