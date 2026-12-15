#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocalSocket>
#include <QProcess>
#include <QStringList>
#include <QTemporaryDir>
#include <QTextStream>
#include <QUrl>

namespace {
QJsonArray outputs() {
    QJsonArray result;
    QString value = qEnvironmentVariable("XDPH_OUTPUT_SHARING_LIST");
    while (!value.isEmpty() && result.size() < 12) {
        const auto colon = value.indexOf(':');
        if (colon < 0)
            break;
        bool valid = false;
        const int length = value.left(colon).toInt(&valid);
        value.remove(0, colon + 1);
        if (!valid || length < 1 || length > value.size())
            break;
        const QString name = value.left(length);
        value.remove(0, length);
        if (!value.startsWith(':'))
            break;
        value.remove(0, 1);
        const int end = value.indexOf(';');
        if (end < 0)
            break;
        const QStringList fields = value.left(end).split(':');
        value.remove(0, end + 1);
        if (fields.size() == 4)
            result.append(QJsonObject{{"name", name}, {"width", fields[2].toInt()}, {"height", fields[3].toInt()}});
    }
    return result;
}

QJsonArray windows() {
    QJsonArray result;
    QString value = qEnvironmentVariable("XDPH_WINDOW_SHARING_LIST");
    while (!value.isEmpty() && result.size() < 200) {
        const auto idEnd = value.indexOf("[HC>]");
        if (idEnd < 0)
            break;
        const QString id = value.left(idEnd);
        value.remove(0, idEnd + 5);
        const auto classEnd = value.indexOf("[HT>]");
        if (classEnd < 0)
            break;
        const QString app = value.left(classEnd);
        value.remove(0, classEnd + 5);
        const auto titleEnd = value.indexOf("[HE>]");
        if (titleEnd < 0)
            break;
        const QString title = value.left(titleEnd);
        value.remove(0, titleEnd + 5);
        const auto addressEnd = value.indexOf("[HA>]");
        if (addressEnd < 0)
            break;
        value.remove(0, addressEnd + 5);
        bool valid = false;
        const quint32 number = id.toUInt(&valid);
        if (valid)
            result.append(
                QJsonObject{{"id", QString::number(number)}, {"app", app.left(100)}, {"title", title.left(180)}});
    }
    return result;
}

QJsonDocument hyprlandQuery(const QString &name) {
    QProcess process;
    process.start("hyprctl", {name, "-j"});
    if (!process.waitForStarted(700) || !process.waitForFinished(700) || process.exitCode() != 0)
        return {};
    return QJsonDocument::fromJson(process.readAllStandardOutput());
}

QString initiatingOutput(const QJsonArray &allowedOutputs) {
    const QJsonDocument activeWindow = hyprlandQuery("activewindow");
    const QJsonDocument monitors = hyprlandQuery("monitors");
    const int monitorId = activeWindow.object().value("monitor").toInt(-1);
    if (!monitors.isArray())
        return {};
    const auto allowedName = [&](const QJsonObject &monitor) -> QString {
        const QString name = monitor.value("name").toString();
        for (const auto &output : allowedOutputs) {
            if (output.toObject().value("name").toString() == name)
                return name;
        }
        return {};
    };
    for (const auto &entry : monitors.array()) {
        const QJsonObject monitor = entry.toObject();
        if (monitorId >= 0 && monitor.value("id").toInt(-1) == monitorId) {
            const QString name = allowedName(monitor);
            if (!name.isEmpty())
                return name;
        }
    }
    const QJsonObject cursor = hyprlandQuery("cursorpos").object();
    const int cursorX = cursor.value("x").toInt(-1);
    const int cursorY = cursor.value("y").toInt(-1);
    for (const auto &entry : monitors.array()) {
        const QJsonObject monitor = entry.toObject();
        const int x = monitor.value("x").toInt();
        const int y = monitor.value("y").toInt();
        if (cursorX < x || cursorY < y || cursorX >= x + monitor.value("width").toInt() ||
            cursorY >= y + monitor.value("height").toInt())
            continue;
        return allowedName(monitor);
    }
    return {};
}

QJsonArray withPreviews(const QJsonArray &allowedOutputs, const QString &directory) {
    QJsonArray result;
    const QString grim = qEnvironmentVariable("QS_GRIM_PATH", "grim");
    int index = 0;
    for (const auto &entry : allowedOutputs) {
        QJsonObject output = entry.toObject();
        const QString name = output.value("name").toString();
        const QString file = directory + QString("/display-%1.jpg").arg(index++);
        QProcess capture;
        capture.start(grim, {"-o", name, "-s", "0.25", "-t", "jpeg", "-q", "70", file});
        if (capture.waitForStarted(500) && capture.waitForFinished(1200) && capture.exitCode() == 0 &&
            QFileInfo(file).size() > 0)
            output.insert("preview", QUrl::fromLocalFile(file).toString());
        result.append(output);
    }
    return result;
}

int fallback(const QStringList &arguments) {
    const QString binary = qEnvironmentVariable("QS_SCREEN_PICKER_FALLBACK");
    if (binary.isEmpty())
        return 1;
    QProcess process;
    process.start(binary, arguments);
    if (!process.waitForStarted(3000) || !process.waitForFinished(-1))
        return 1;
    QTextStream(stdout) << QString::fromUtf8(process.readAllStandardOutput());
    return process.exitCode();
}
}

int main(int argc, char **argv) {
    QCoreApplication app(argc, argv);
    const QStringList arguments = app.arguments().mid(1);
    const QJsonArray allowedOutputs = outputs();
    const QJsonArray allowedWindows = windows();
    if (allowedOutputs.isEmpty() && allowedWindows.isEmpty())
        return fallback(arguments);

    QLocalSocket socket;
    const QString runtime = qEnvironmentVariable("XDG_RUNTIME_DIR", QDir::tempPath());
    socket.connectToServer(
        qEnvironmentVariable("QS_SCREEN_PICKER_SOCKET_PATH", runtime + "/inspire-screen-picker.sock"));
    if (!socket.waitForConnected(2000))
        return fallback(arguments);

    const QString originOutput = initiatingOutput(allowedOutputs);
    QTemporaryDir previewDirectory;
    const QJsonArray displayOutputs =
        previewDirectory.isValid() ? withPreviews(allowedOutputs, previewDirectory.path()) : allowedOutputs;

    const bool allowToken = arguments.contains("--allow-token");
    const QJsonObject request{{"outputs", displayOutputs},
                              {"windows", allowedWindows},
                              {"allowToken", allowToken},
                              {"initiatingOutput", originOutput}};
    socket.write(QJsonDocument(request).toJson(QJsonDocument::Compact) + '\n');
    if (!socket.waitForBytesWritten(2000))
        return fallback(arguments);
    QByteArray response;
    while (!response.contains('\n') && socket.state() == QLocalSocket::ConnectedState && response.size() < 65536) {
        if (!socket.waitForReadyRead(300000))
            return 1;
        response += socket.readAll();
    }
    const auto document = QJsonDocument::fromJson(response.left(response.indexOf('\n')));
    if (!document.isObject())
        return 1;
    const auto choice = document.object();
    const QString type = choice.value("type").toString();
    const QString id = choice.value("id").toString();
    QString selection;
    if (type == "screen" || type == "region") {
        bool found = false;
        QJsonObject selected;
        for (const auto &entry : allowedOutputs) {
            if (entry.toObject().value("name").toString() == id) {
                found = true;
                selected = entry.toObject();
                break;
            }
        }
        if (!found)
            return 1;
        if (type == "screen")
            selection = "screen:" + id;
        else {
            const int x = choice.value("x").toInt(-1);
            const int y = choice.value("y").toInt(-1);
            const int width = choice.value("width").toInt(-1);
            const int height = choice.value("height").toInt(-1);
            if (x < 0 || y < 0 || width < 1 || height < 1 || x + width > selected.value("width").toInt() ||
                y + height > selected.value("height").toInt())
                return 1;
            selection = QString("region:%1@%2,%3,%4,%5").arg(id).arg(x).arg(y).arg(width).arg(height);
        }
    } else if (type == "window") {
        bool found = false;
        for (const auto &entry : allowedWindows) {
            if (entry.toObject().value("id").toString() == id) {
                found = true;
                break;
            }
        }
        if (!found)
            return 1;
        selection = "window:" + id;
    } else
        return 1;
    socket.waitForDisconnected(500);
    QTextStream(stdout) << "[SELECTION]" << (choice.value("remember").toBool(allowToken) ? "r/" : "/") << selection
                        << '\n';
    return 0;
}
