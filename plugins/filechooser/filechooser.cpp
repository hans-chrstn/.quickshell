#include "filechooser.hpp"

#include <QDBusArgument>
#include <QDBusMetaType>
#include <QDBusPendingCallWatcher>
#include <QDBusVariant>
#include <QDir>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QMimeDatabase>
#include <QUrl>

#include <algorithm>

QDBusArgument &operator<<(QDBusArgument &argument, const PortalFilterPattern &value) {
    argument.beginStructure();
    argument << value.type << value.value;
    argument.endStructure();
    return argument;
}

const QDBusArgument &operator>>(const QDBusArgument &argument, PortalFilterPattern &value) {
    argument.beginStructure();
    argument >> value.type >> value.value;
    argument.endStructure();
    return argument;
}

QDBusArgument &operator<<(QDBusArgument &argument, const PortalFilter &value) {
    argument.beginStructure();
    argument << value.name << value.patterns;
    argument.endStructure();
    return argument;
}

const QDBusArgument &operator>>(const QDBusArgument &argument, PortalFilter &value) {
    argument.beginStructure();
    argument >> value.name >> value.patterns;
    argument.endStructure();
    return argument;
}

QDBusArgument &operator<<(QDBusArgument &argument, const PortalChoiceItem &value) {
    argument.beginStructure();
    argument << value.id << value.label;
    argument.endStructure();
    return argument;
}

const QDBusArgument &operator>>(const QDBusArgument &argument, PortalChoiceItem &value) {
    argument.beginStructure();
    argument >> value.id >> value.label;
    argument.endStructure();
    return argument;
}

QDBusArgument &operator<<(QDBusArgument &argument, const PortalChoice &value) {
    argument.beginStructure();
    argument << value.id << value.label << value.items << value.selected;
    argument.endStructure();
    return argument;
}

const QDBusArgument &operator>>(const QDBusArgument &argument, PortalChoice &value) {
    argument.beginStructure();
    argument >> value.id >> value.label >> value.items >> value.selected;
    argument.endStructure();
    return argument;
}

QDBusArgument &operator<<(QDBusArgument &argument, const PortalChoiceResult &value) {
    argument.beginStructure();
    argument << value.id << value.selected;
    argument.endStructure();
    return argument;
}

const QDBusArgument &operator>>(const QDBusArgument &argument, PortalChoiceResult &value) {
    argument.beginStructure();
    argument >> value.id >> value.selected;
    argument.endStructure();
    return argument;
}

namespace {
QVariant unwrapped(const QVariant &value) {
    if (value.metaType() == QMetaType::fromType<QDBusVariant>())
        return value.value<QDBusVariant>().variant();
    return value;
}

template <typename T> T option(const QVariantMap &options, const QString &name) {
    const auto value = unwrapped(options.value(name));
    if (value.metaType() == QMetaType::fromType<QDBusArgument>())
        return qdbus_cast<T>(value.value<QDBusArgument>());
    return value.value<T>();
}

QString decodedPath(const QByteArray &bytes) {
    if (bytes.isEmpty())
        return {};
    return QString::fromUtf8(bytes.constData(), bytes.indexOf('\0') >= 0 ? bytes.indexOf('\0') : bytes.size());
}

QString cleanLabel(QString label) {
    label.remove('_');
    return label.left(80);
}

QString uniqueSavePath(const QString &folder, const QString &name) {
    QFileInfo file(name);
    QString candidate = QDir(folder).filePath(name);
    for (int suffix = 1; QFileInfo::exists(candidate) && suffix < 1000; ++suffix) {
        const QString nextName =
            file.completeSuffix().isEmpty()
                ? file.fileName() + QStringLiteral(" (%1)").arg(suffix)
                : file.completeBaseName() + QStringLiteral(" (%1).").arg(suffix) + file.completeSuffix();
        candidate = QDir(folder).filePath(nextName);
    }
    return candidate;
}
} // namespace

PortalRequest::PortalRequest(QObject *parent) : QObject(parent) {}

uint PortalRequest::version() const {
    return 2;
}

void PortalRequest::Close() {
    emit closeRequested();
}

FileChooserBackend::FileChooserBackend(QDBusConnection bus, QObject *parent) : QObject(parent), m_bus(std::move(bus)) {
    qDBusRegisterMetaType<PortalFilterPattern>();
    qDBusRegisterMetaType<PortalFilter>();
    qDBusRegisterMetaType<QList<PortalFilterPattern>>();
    qDBusRegisterMetaType<QList<PortalFilter>>();
    qDBusRegisterMetaType<PortalChoiceItem>();
    qDBusRegisterMetaType<PortalChoice>();
    qDBusRegisterMetaType<QList<PortalChoiceItem>>();
    qDBusRegisterMetaType<QList<PortalChoice>>();
    qDBusRegisterMetaType<PortalChoiceResult>();
    qDBusRegisterMetaType<QList<PortalChoiceResult>>();
}

void FileChooserBackend::OpenFile(const QDBusObjectPath &handle, const QString &appId, const QString &parentWindow,
                                  const QString &title, const QVariantMap &options, uint &response,
                                  QVariantMap &results) {
    Q_UNUSED(parentWindow)
    response = 2;
    results.clear();
    begin("open", handle, appId, title, options);
}

void FileChooserBackend::SaveFile(const QDBusObjectPath &handle, const QString &appId, const QString &parentWindow,
                                  const QString &title, const QVariantMap &options, uint &response,
                                  QVariantMap &results) {
    Q_UNUSED(parentWindow)
    response = 2;
    results.clear();
    begin("save", handle, appId, title, options);
}

void FileChooserBackend::SaveFiles(const QDBusObjectPath &handle, const QString &appId, const QString &parentWindow,
                                   const QString &title, const QVariantMap &options, uint &response,
                                   QVariantMap &results) {
    Q_UNUSED(parentWindow)
    response = 2;
    results.clear();
    begin("save-files", handle, appId, title, options);
}

QJsonObject FileChooserBackend::requestData(const QString &mode, const QString &appId, const QString &title,
                                            const QVariantMap &options, Pending &pending) const {
    QJsonObject data;
    data.insert("mode", mode);
    data.insert("appId", appId.left(160));
    data.insert("title", title.left(160));
    data.insert("acceptLabel", cleanLabel(option<QString>(options, "accept_label")));
    data.insert("multiple", mode == "open" && option<bool>(options, "multiple"));
    data.insert("directory", mode == "open" && option<bool>(options, "directory"));

    QString folder = decodedPath(option<QByteArray>(options, "current_folder"));
    QString name = option<QString>(options, "current_name");
    const QString currentFile = decodedPath(option<QByteArray>(options, "current_file"));
    if (mode == "save" && !currentFile.isEmpty()) {
        folder = QFileInfo(currentFile).absolutePath();
        name = QFileInfo(currentFile).fileName();
    }
    data.insert("folder", QFileInfo(folder).isDir() ? folder : QDir::homePath());
    data.insert("name", name.left(255));

    if (options.contains("filters"))
        pending.filters = option<QList<PortalFilter>>(options, "filters");
    const PortalFilter currentFilter = option<PortalFilter>(options, "current_filter");
    QJsonArray filters;
    QMimeDatabase mimeDatabase;
    int initialFilter = 0;
    for (int index = 0; index < pending.filters.size() && index < 32; ++index) {
        const auto &filter = pending.filters.at(index);
        if (!currentFilter.name.isEmpty() && filter.name == currentFilter.name)
            initialFilter = index;
        QJsonArray patterns;
        for (const auto &pattern : filter.patterns) {
            if (pattern.type == 0)
                patterns.append(pattern.value);
            else if (pattern.type == 1) {
                const auto mime = mimeDatabase.mimeTypeForName(pattern.value);
                for (const auto &glob : mime.globPatterns())
                    patterns.append(glob);
            }
        }
        filters.append(QJsonObject{{"name", filter.name.left(80)}, {"patterns", patterns}});
    }
    data.insert("filters", filters);
    data.insert("initialFilter", initialFilter);

    if (options.contains("choices"))
        pending.choices = option<QList<PortalChoice>>(options, "choices");
    QJsonArray choices;
    for (const auto &choice : pending.choices) {
        QJsonArray items;
        for (const auto &item : choice.items)
            items.append(QJsonObject{{"id", item.id}, {"label", item.label}});
        choices.append(
            QJsonObject{{"id", choice.id}, {"label", choice.label}, {"items", items}, {"selected", choice.selected}});
    }
    data.insert("choices", choices);

    if (mode == "save-files") {
        const auto files = option<QList<QByteArray>>(options, "files");
        QJsonArray names;
        for (const auto &file : files) {
            const auto name = decodedPath(file);
            if (!name.isEmpty() && QFileInfo(name).fileName() == name) {
                pending.files.append(name);
                names.append(name);
            }
        }
        data.insert("files", names);
    }
    return data;
}

void FileChooserBackend::begin(const QString &mode, const QDBusObjectPath &handle, const QString &appId,
                               const QString &title, const QVariantMap &options) {
    if (!calledFromDBus())
        return;
    const QString path = handle.path();
    if (m_pending.contains(path)) {
        sendErrorReply(QDBusError::InvalidArgs, "Duplicate request handle");
        return;
    }
    setDelayedReply(true);
    auto *pending = new Pending;
    pending->message = message();
    pending->mode = mode;
    pending->socket = new QLocalSocket(this);
    pending->timeout = new QTimer(this);
    pending->request = new PortalRequest(this);
    m_pending.insert(path, pending);

    if (!m_bus.registerObject(path, pending->request,
                              QDBusConnection::ExportAllSlots | QDBusConnection::ExportAllSignals |
                                  QDBusConnection::ExportAllProperties)) {
        finish(path, 2);
        return;
    }
    emit pending->request->Created();
    connect(pending->request, &PortalRequest::closeRequested, this, [this, path] {
        if (auto *current = m_pending.value(path, nullptr); current && current->delegated) {
            auto close = QDBusMessage::createMethodCall("org.freedesktop.impl.portal.desktop.gtk", path,
                                                        "org.freedesktop.impl.portal.Request", "Close");
            m_bus.asyncCall(close);
        }
        finish(path, 1);
    });

    const QJsonObject data = requestData(mode, appId, title, options, *pending);
    pending->timeout->setSingleShot(true);
    pending->timeout->setInterval(300000);
    connect(pending->timeout, &QTimer::timeout, this, [this, path] { finish(path, 2); });
    connect(pending->socket, &QLocalSocket::connected, this, [pending, data] {
        pending->socket->write(QJsonDocument(data).toJson(QJsonDocument::Compact) + '\n');
        pending->socket->flush();
    });
    connect(pending->socket, &QLocalSocket::readyRead, this, [this, path] { consume(path); });
    connect(pending->socket, &QLocalSocket::errorOccurred, this,
            [this, path](QLocalSocket::LocalSocketError) { delegateToGtk(path); });
    const QString socketPath = qEnvironmentVariable(
        "QS_FILECHOOSER_SOCKET_PATH", qEnvironmentVariable("XDG_RUNTIME_DIR") + "/inspire-filechooser.sock");
    pending->socket->connectToServer(socketPath);
    pending->timeout->start();
}

void FileChooserBackend::delegateToGtk(const QString &path) {
    auto *pending = m_pending.value(path, nullptr);
    if (!pending || pending->delegated)
        return;
    if (qEnvironmentVariableIsSet("QS_FILECHOOSER_SOCKET_PATH")) {
        finish(path, 2);
        return;
    }
    pending->delegated = true;
    pending->socket->disconnect(this);
    auto call =
        QDBusMessage::createMethodCall("org.freedesktop.impl.portal.desktop.gtk", "/org/freedesktop/portal/desktop",
                                       "org.freedesktop.impl.portal.FileChooser", pending->message.member());
    call.setArguments(pending->message.arguments());
    auto *watcher = new QDBusPendingCallWatcher(m_bus.asyncCall(call, 300000), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, path](QDBusPendingCallWatcher *completed) {
        const auto reply = completed->reply();
        completed->deleteLater();
        auto *current = m_pending.value(path, nullptr);
        if (!current)
            return;
        if (reply.type() != QDBusMessage::ReplyMessage || reply.arguments().size() != 2) {
            finish(path, 2);
            return;
        }
        m_bus.send(current->message.createReply(reply.arguments()));
        release(path, current);
    });
}

void FileChooserBackend::consume(const QString &path) {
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
    const auto object = document.object();
    const int response = object.value("response").toInt(2);
    finish(path, response >= 0 && response <= 2 ? static_cast<uint>(response) : 2, object);
}

void FileChooserBackend::finish(const QString &path, uint response, const QJsonObject &selection) {
    auto *pending = m_pending.value(path, nullptr);
    if (!pending)
        return;
    QVariantMap results;
    if (response == 0) {
        const auto selectedPaths = selection.value("paths").toArray();
        QStringList uris;
        const bool saveFiles = pending->mode == "save-files";
        const int limit = pending->mode == "save" ? 1 : 64;
        for (const auto &value : selectedPaths) {
            const QString selected = QDir::cleanPath(value.toString());
            if (!QDir::isAbsolutePath(selected))
                continue;
            if (pending->mode == "open" && !QFileInfo::exists(selected))
                continue;
            if (saveFiles) {
                if (!QFileInfo(selected).isDir())
                    continue;
                for (const auto &name : pending->files)
                    uris.append(QUrl::fromLocalFile(uniqueSavePath(selected, name)).toString());
                break;
            }
            uris.append(QUrl::fromLocalFile(selected).toString());
            if (uris.size() >= limit)
                break;
        }
        if (uris.isEmpty() || saveFiles && uris.size() != pending->files.size()) {
            response = 2;
        } else {
            results.insert("uris", uris);
            const int filterIndex = selection.value("filterIndex").toInt();
            if (filterIndex >= 0 && filterIndex < pending->filters.size())
                results.insert("current_filter", QVariant::fromValue(pending->filters.at(filterIndex)));
            QList<PortalChoiceResult> chosen;
            const auto choiceValues = selection.value("choices").toObject();
            for (const auto &choice : pending->choices) {
                QString selected = choiceValues.value(choice.id).toString(choice.selected);
                if (choice.items.isEmpty()) {
                    if (selected != "true" && selected != "false")
                        selected = choice.selected;
                } else {
                    const auto valid =
                        std::any_of(choice.items.cbegin(), choice.items.cend(),
                                    [&selected](const PortalChoiceItem &item) { return item.id == selected; });
                    if (!valid)
                        selected = choice.selected;
                }
                chosen.append({choice.id, selected});
            }
            if (!chosen.isEmpty())
                results.insert("choices", QVariant::fromValue(chosen));
        }
    }
    m_bus.send(pending->message.createReply({QVariant::fromValue(response), QVariant::fromValue(results)}));
    release(path, pending);
}

void FileChooserBackend::release(const QString &path, Pending *pending) {
    m_pending.remove(path);
    m_bus.unregisterObject(path);
    pending->socket->disconnect(this);
    QLocalSocket *socket = pending->socket;
    connect(socket, &QLocalSocket::disconnected, socket, &QObject::deleteLater);
    QTimer::singleShot(2000, socket, &QObject::deleteLater);
    pending->timeout->deleteLater();
    pending->request->deleteLater();
    delete pending;
}
