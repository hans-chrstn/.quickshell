#pragma once

#include <QObject>
#include <QStringList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

class FileManagerService final : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QStringList bookmarks READ bookmarks NOTIFY bookmarksChanged)

  public:
    explicit FileManagerService(QObject *parent = nullptr);

    QStringList bookmarks() const;
    Q_INVOKABLE QVariantMap createFile(const QString &folder, const QString &name);
    Q_INVOKABLE QVariantMap createDirectory(const QString &folder, const QString &name);
    Q_INVOKABLE QVariantMap moveToTrash(const QString &path);
    Q_INVOKABLE QVariantMap addBookmark(const QString &path);
    Q_INVOKABLE QVariantMap removeBookmark(const QString &path);

  signals:
    void bookmarksChanged();

  private:
    QStringList m_bookmarks;
    bool saveBookmarks();
};
