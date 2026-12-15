#include "print.hpp"

#include <QDBusArgument>
#include <QDBusVariant>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QFutureWatcher>
#include <QJsonArray>
#include <QProcess>
#include <QRandomGenerator>
#include <QRegularExpression>
#include <QSaveFile>
#include <QStandardPaths>
#include <QTemporaryFile>
#include <QUrl>
#include <QtConcurrent>

#include <unistd.h>

namespace {
QVariant unwrapped(const QVariant &value) {
    return value.metaType() == QMetaType::fromType<QDBusVariant>() ? value.value<QDBusVariant>().variant() : value;
}

QStringList stringListValue(const QVariant &value) {
    const QVariant actual = unwrapped(value);
    return actual.metaType() == QMetaType::fromType<QDBusArgument>()
               ? qdbus_cast<QStringList>(actual.value<QDBusArgument>())
               : actual.toStringList();
}

QString textValue(const QVariantMap &values, const QString &key) {
    return unwrapped(values.value(key)).toString();
}

QString tool(const char *variable, const QString &fallback) {
    return qEnvironmentVariable(variable, fallback);
}

QStringList printers() {
    QProcess process;
    process.start(tool("QS_PORTAL_LPSTAT_PATH", QStringLiteral("lpstat")), {"-e"});
    if (!process.waitForFinished(2500) || process.exitStatus() != QProcess::NormalExit || process.exitCode() != 0)
        return {};
    QStringList names;
    for (const QString &line : QString::fromUtf8(process.readAllStandardOutput()).split('\n', Qt::SkipEmptyParts)) {
        const QString name = line.section(' ', 0, 0).trimmed();
        if (!name.isEmpty() && !names.contains(name))
            names.append(name.left(160));
        if (names.size() >= 64)
            break;
    }
    return names;
}

QString transformRanges(const QString &ranges, int offset) {
    if (ranges.isEmpty() || ranges.size() > 128)
        return {};
    QStringList converted;
    for (const QString &part : ranges.split(',')) {
        const QStringList bounds = part.split('-');
        if (bounds.isEmpty() || bounds.size() > 2)
            return {};
        bool firstValid = false;
        const int first = bounds[0].toInt(&firstValid);
        if (!firstValid || first + offset < 0 || first > 1000000)
            return {};
        if (bounds.size() == 1) {
            converted.append(QString::number(first + offset));
            continue;
        }
        bool lastValid = false;
        const int last = bounds[1].toInt(&lastValid);
        if (!lastValid || last < first || last > 1000000)
            return {};
        converted.append(QString::number(first + offset) + '-' + QString::number(last + offset));
    }
    return converted.join(',');
}

bool pageModeAllowed(const QJsonObject &reply, const QJsonObject &request) {
    const QString mode = reply.value("pageMode").toString();
    return mode == "all" || mode == "ranges" || (mode == "current" && request.value("hasCurrentPage").toBool()) ||
           (mode == "selection" && request.value("hasSelectedPages").toBool());
}

uint writeOutput(int input, const QVariantMap &settings) {
    const QUrl uri(textValue(settings, "output-uri"));
    if (!uri.isValid() || !uri.isLocalFile())
        return 2;
    const QString path = uri.toLocalFile();
    if (!QFileInfo(path).isAbsolute() || !path.endsWith(".pdf", Qt::CaseInsensitive) ||
        (QFile::exists(path) && !settings.value("inspire-output-replace").toBool()) || !QFileInfo(path).dir().exists())
        return 2;
    QSaveFile destination(path);
    if (!destination.open(QIODevice::WriteOnly))
        return 2;
    QFile source;
    if (!source.open(input, QIODevice::ReadOnly, QFileDevice::DontCloseHandle))
        return 2;
    const QByteArray signature = source.read(5);
    if (signature != "%PDF-" || destination.write(signature) != signature.size())
        return 2;
    qint64 total = 0;
    while (!source.atEnd()) {
        const QByteArray chunk = source.read(65536);
        if (chunk.isEmpty() && source.error() != QFileDevice::NoError)
            return 2;
        total += chunk.size();
        if (total > 256 * 1024 * 1024 || destination.write(chunk) != chunk.size())
            return 2;
    }
    return destination.commit() ? 0 : 2;
}

uint submitPrinter(int input, const QVariantMap &settings, const QString &title) {
    const QString printer = textValue(settings, "printer");
    if (!printers().contains(printer))
        return 2;
    QTemporaryFile file;
    if (!file.open())
        return 2;
    QFile source;
    if (!source.open(input, QIODevice::ReadOnly, QFileDevice::DontCloseHandle))
        return 2;
    qint64 total = 0;
    while (!source.atEnd()) {
        const QByteArray chunk = source.read(65536);
        if (chunk.isEmpty() && source.error() != QFileDevice::NoError)
            return 2;
        total += chunk.size();
        if (total > 256 * 1024 * 1024 || file.write(chunk) != chunk.size())
            return 2;
    }
    file.flush();
    QStringList args{"-d", printer, "-t", title.left(160)};
    const int copies = textValue(settings, "n-copies").toInt();
    args.append({"-n", QString::number(qBound(1, copies, 99))});
    const QString orientation = textValue(settings, "orientation");
    if (orientation == "landscape")
        args.append({"-o", "orientation-requested=4"});
    else if (orientation == "reverse-portrait")
        args.append({"-o", "orientation-requested=6"});
    else if (orientation == "reverse-landscape")
        args.append({"-o", "orientation-requested=5"});
    const QString duplex = textValue(settings, "duplex");
    if (duplex == "horizontal")
        args.append({"-o", "sides=two-sided-short-edge"});
    else if (duplex == "vertical")
        args.append({"-o", "sides=two-sided-long-edge"});
    else
        args.append({"-o", "sides=one-sided"});
    const QString paper = textValue(settings, "paper-format");
    if (!paper.isEmpty() && QRegularExpression("^[A-Za-z0-9_.-]{1,64}$").match(paper).hasMatch())
        args.append({"-o", "media=" + paper});
    const QString color = textValue(settings, "use-color");
    if (color == "true" || color == "false")
        args.append({"-o", color == "true" ? "print-color-mode=color" : "print-color-mode=monochrome"});
    const QString quality = textValue(settings, "quality");
    if (quality == "draft" || quality == "low")
        args.append({"-o", "print-quality=3"});
    else if (quality == "normal")
        args.append({"-o", "print-quality=4"});
    else if (quality == "high")
        args.append({"-o", "print-quality=5"});
    const QString collate = textValue(settings, "collate");
    if (collate == "true" || collate == "false")
        args.append({"-o", "Collate=" + collate});
    const QString numberUp = textValue(settings, "number-up");
    if (QStringList{"1", "2", "4", "6", "9", "16"}.contains(numberUp))
        args.append({"-o", "number-up=" + numberUp});
    const QString ranges = textValue(settings, "page-ranges");
    if (textValue(settings, "print-pages") == "ranges" && !ranges.isEmpty()) {
        const QString cupsRanges = transformRanges(ranges, 1);
        if (cupsRanges.isEmpty())
            return 2;
        args.append({"-o", "page-ranges=" + cupsRanges});
    }
    args.append(file.fileName());
    QProcess process;
    process.start(tool("QS_PORTAL_LP_PATH", QStringLiteral("lp")), args);
    if (!process.waitForFinished(60000) || process.exitStatus() != QProcess::NormalExit || process.exitCode() != 0)
        return 2;
    return 0;
}
}

PrintAdaptor::PrintAdaptor(PortalDialogBroker *broker, QObject *parent)
    : QDBusAbstractAdaptor(parent), m_broker(broker) {}

uint PrintAdaptor::version() const {
    return 1;
}

QJsonObject PrintAdaptor::requestData(const QString &appId, const QString &title, const QVariantMap &settings,
                                      const QVariantMap &options) const {
    QJsonArray available;
    for (const QString &name : printers())
        available.append(name);
    QString baseName = title.trimmed().left(80);
    baseName.replace('/', '-');
    if (baseName.isEmpty())
        baseName = "Document";
    const QString documents = QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation);
    const QString folder = QDir(documents).exists() ? documents : QDir::homePath();
    return {{"appId", appId.left(160)},
            {"title", title.left(160)},
            {"printers", available},
            {"printer", textValue(settings, "printer")},
            {"copies", qBound(1, textValue(settings, "n-copies").toInt(), 99)},
            {"orientation", textValue(settings, "orientation")},
            {"duplex", textValue(settings, "duplex")},
            {"printPages", textValue(settings, "print-pages")},
            {"pageRanges", transformRanges(textValue(settings, "page-ranges"), 1)},
            {"hasCurrentPage", unwrapped(options.value("has_current_page")).toBool()},
            {"hasSelectedPages", unwrapped(options.value("has_selected_pages")).toBool()},
            {"outputPath", folder + '/' + baseName + ".pdf"},
            {"allowPdf", !options.contains("supported_output_file_formats") ||
                             stringListValue(options.value("supported_output_file_formats")).contains("pdf")}};
}

QVariantMap PrintAdaptor::selectedSettings(const QJsonObject &reply, const QVariantMap &initial) const {
    QVariantMap settings = initial;
    const QString printer = reply.value("printer").toString();
    if (printer == "file") {
        const QString path = reply.value("outputPath").toString();
        if (!QFileInfo(path).isAbsolute() || !path.endsWith(".pdf", Qt::CaseInsensitive))
            return {};
        settings.insert("printer", "file");
        settings.insert("output-file-format", "PDF");
        settings.insert("output-uri", QUrl::fromLocalFile(path).toString());
        settings.insert("inspire-output-replace", reply.value("replace").toBool());
    } else if (printers().contains(printer)) {
        settings.insert("printer", printer);
        settings.remove("output-uri");
    } else {
        return {};
    }
    settings.insert("n-copies", QString::number(qBound(1, reply.value("copies").toInt(1), 99)));
    const QString orientation = reply.value("orientation").toString();
    settings.insert("orientation", orientation == "landscape" ? "landscape" : "portrait");
    const QString duplex = reply.value("duplex").toString();
    settings.insert("duplex", duplex == "vertical" || duplex == "horizontal" ? duplex : "simplex");
    const QString mode = reply.value("pageMode").toString();
    const QString ranges = reply.value("pageRanges").toString();
    if (mode == "ranges") {
        const QString portalRanges = transformRanges(ranges, -1);
        if (portalRanges.isEmpty())
            return {};
        settings.insert("print-pages", "ranges");
        settings.insert("page-ranges", portalRanges);
    } else {
        settings.insert("print-pages", mode == "current" || mode == "selection" ? mode : "all");
        settings.remove("page-ranges");
    }
    return settings;
}

void PrintAdaptor::PreparePrint(const QDBusObjectPath &handle, const QString &appId, const QString &parentWindow,
                                const QString &title, const QVariantMap &settings, const QVariantMap &pageSetup,
                                const QVariantMap &options, const QDBusMessage &message, uint &response,
                                QVariantMap &results) {
    Q_UNUSED(parentWindow)
    response = 2;
    results.clear();
    message.setDelayedReply(true);
    const QJsonObject data = requestData(appId, title, settings, options);
    m_broker->begin("print-prepare", message, handle, appId, data, {}, {}, {}, {},
                    [this, appId, settings, pageSetup, data](uint decision, const QJsonObject &reply,
                                                             const QDBusMessage &original) {
                        QVariantMap result;
                        if (decision == 0) {
                            const QVariantMap selected =
                                !pageModeAllowed(reply, data) || (reply.value("printer").toString() == "file" &&
                                                                  !data.value("allowPdf").toBool())
                                    ? QVariantMap{}
                                    : selectedSettings(reply, settings);
                            for (auto it = m_prepared.begin(); it != m_prepared.end();) {
                                if (it->expiry <= QDateTime::currentDateTimeUtc())
                                    it = m_prepared.erase(it);
                                else
                                    ++it;
                            }
                            if (selected.isEmpty() || m_prepared.size() >= 64)
                                decision = 2;
                            else {
                                uint token = 0;
                                do {
                                    token = QRandomGenerator::global()->generate();
                                } while (token == 0 || m_prepared.contains(token));
                                QVariantMap selectedPageSetup = pageSetup;
                                selectedPageSetup.insert("Orientation", textValue(selected, "orientation"));
                                m_prepared.insert(token, {appId, selected, selectedPageSetup,
                                                          QDateTime::currentDateTimeUtc().addSecs(600)});
                                QVariantMap publicSettings = selected;
                                publicSettings.remove("inspire-output-replace");
                                result.insert("settings", publicSettings);
                                result.insert("page-setup", selectedPageSetup);
                                result.insert("token", token);
                            }
                        }
                        QDBusConnection::sessionBus().send(original.createReply(QVariantList{decision, result}));
                    });
}

void PrintAdaptor::Print(const QDBusObjectPath &handle, const QString &appId, const QString &parentWindow,
                         const QString &title, const QDBusUnixFileDescriptor &fd, const QVariantMap &options,
                         const QDBusMessage &message, uint &response, QVariantMap &results) {
    Q_UNUSED(parentWindow)
    response = 2;
    results.clear();
    message.setDelayedReply(true);
    if (!fd.isValid()) {
        QDBusConnection::sessionBus().send(message.createReply(QVariantList{2u, QVariantMap{}}));
        return;
    }
    const uint token = unwrapped(options.value("token")).toUInt();
    auto prepared = m_prepared.take(token);
    if (token && prepared.appId == appId && prepared.expiry > QDateTime::currentDateTimeUtc()) {
        submit(message, fd, prepared.settings);
        return;
    }
    const QJsonObject data = requestData(appId, title, {}, options);
    m_broker->begin("print-submit", message, handle, appId, data, {}, {}, {}, {},
                    [this, fd, data](uint decision, const QJsonObject &reply, const QDBusMessage &original) {
                        if (decision != 0) {
                            QDBusConnection::sessionBus().send(
                                original.createReply(QVariantList{decision, QVariantMap{}}));
                            return;
                        }
                        const QVariantMap selected =
                            !pageModeAllowed(reply, data) ||
                                    (reply.value("printer").toString() == "file" && !data.value("allowPdf").toBool())
                                ? QVariantMap{}
                                : selectedSettings(reply, {});
                        if (selected.isEmpty()) {
                            QDBusConnection::sessionBus().send(original.createReply(QVariantList{2u, QVariantMap{}}));
                            return;
                        }
                        submit(original, fd, selected);
                    });
}

void PrintAdaptor::submit(const QDBusMessage &message, const QDBusUnixFileDescriptor &fd, const QVariantMap &settings) {
    const int input = ::dup(fd.fileDescriptor());
    if (input < 0) {
        QDBusConnection::sessionBus().send(message.createReply(QVariantList{2u, QVariantMap{}}));
        return;
    }
    auto *watcher = new QFutureWatcher<uint>(this);
    connect(watcher, &QFutureWatcher<uint>::finished, this, [watcher, message] {
        QDBusConnection::sessionBus().send(message.createReply(QVariantList{watcher->result(), QVariantMap{}}));
        watcher->deleteLater();
    });
    const QString title = message.arguments().value(3).toString();
    watcher->setFuture(QtConcurrent::run([input, settings, title] {
        const uint result = textValue(settings, "printer") == "file" ? writeOutput(input, settings)
                                                                     : submitPrinter(input, settings, title);
        ::close(input);
        return result;
    }));
}
