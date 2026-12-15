#include "FileManagerService.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSettings>
#include <QStandardPaths>

namespace {
QVariantMap success(const QString &path = {}) {
    return {{"ok", true}, {"path", path}};
}

QVariantMap failure(const QString &message) {
    return {{"ok", false}, {"error", message}};
}

QString settingsPath() {
    return QStandardPaths::writableLocation(QStandardPaths::ConfigLocation) + "/inspire/filepicker.ini";
}

QString destination(const QString &folder, const QString &name) {
    if (name.isEmpty() || name == "." || name == ".." || name.contains('/') || name.contains(QChar::Null))
        return {};
    const QFileInfo parent(folder);
    if (!parent.exists() || !parent.isDir())
        return {};
    return QDir(parent.absoluteFilePath()).filePath(name);
}
} // namespace

FileManagerService::FileManagerService(QObject *parent) : QObject(parent) {
    QSettings settings(settingsPath(), QSettings::IniFormat);
    const auto saved = settings.value("bookmarks").toStringList();
    for (const auto &path : saved) {
        const QFileInfo info(path);
        const auto normalized = QDir::cleanPath(info.absoluteFilePath());
        if (info.isAbsolute() && !m_bookmarks.contains(normalized))
            m_bookmarks.append(normalized);
    }
}

QStringList FileManagerService::bookmarks() const {
    return m_bookmarks;
}

QVariantMap FileManagerService::createFile(const QString &folder, const QString &name) {
    const auto path = destination(folder, name);
    if (path.isEmpty())
        return failure("Enter a valid file name and folder");
    if (QFileInfo(path).exists() || QFileInfo(path).isSymLink())
        return failure("A file with that name already exists");
    QFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::NewOnly))
        return failure(file.errorString());
    file.close();
    return success(path);
}

QVariantMap FileManagerService::createDirectory(const QString &folder, const QString &name) {
    const auto path = destination(folder, name);
    if (path.isEmpty())
        return failure("Enter a valid folder name and location");
    if (QFileInfo(path).exists() || QFileInfo(path).isSymLink())
        return failure("A folder with that name already exists");
    if (!QDir(folder).mkdir(name))
        return failure("Could not create the folder");
    return success(path);
}

QVariantMap FileManagerService::moveToTrash(const QString &path) {
    const QFileInfo info(path);
    const auto normalized = QDir::cleanPath(info.absoluteFilePath());
    if (!info.isAbsolute() || (!info.exists() && !info.isSymLink()))
        return failure("The selected item is no longer available");
    if (normalized == "/" || normalized == QDir::homePath())
        return failure("This location cannot be moved to Trash");
    QFile file(normalized);
    if (!file.moveToTrash())
        return failure(file.errorString().isEmpty() ? "Could not move the item to Trash" : file.errorString());
    if (m_bookmarks.removeAll(normalized) > 0) {
        saveBookmarks();
        emit bookmarksChanged();
    }
    return success(normalized);
}

QVariantMap FileManagerService::addBookmark(const QString &path) {
    const QFileInfo info(path);
    if (!info.isAbsolute() || !info.exists() || !info.isDir())
        return failure("Choose an available folder to bookmark");
    const auto normalized = QDir::cleanPath(info.absoluteFilePath());
    if (m_bookmarks.contains(normalized))
        return success(normalized);
    m_bookmarks.append(normalized);
    if (!saveBookmarks()) {
        m_bookmarks.removeAll(normalized);
        return failure("Could not save the bookmark");
    }
    emit bookmarksChanged();
    return success(normalized);
}

QVariantMap FileManagerService::removeBookmark(const QString &path) {
    const auto normalized = QDir::cleanPath(QFileInfo(path).absoluteFilePath());
    const auto previous = m_bookmarks;
    if (m_bookmarks.removeAll(normalized) > 0) {
        if (!saveBookmarks()) {
            m_bookmarks = previous;
            return failure("Could not remove the bookmark");
        }
        emit bookmarksChanged();
    }
    return success(normalized);
}

bool FileManagerService::saveBookmarks() {
    QSettings settings(settingsPath(), QSettings::IniFormat);
    settings.setValue("bookmarks", m_bookmarks);
    settings.sync();
    return settings.status() == QSettings::NoError;
}
