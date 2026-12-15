#include "../FileManagerService.h"

#include <QDir>
#include <QFileInfo>
#include <QTemporaryDir>
#include <QTest>

class FileManagerServiceTest final : public QObject {
    Q_OBJECT

  private slots:
    void initTestCase() {
        QVERIFY(m_root.isValid());
        qputenv("XDG_CONFIG_HOME", (m_root.path() + "/config").toUtf8());
        qputenv("XDG_DATA_HOME", (m_root.path() + "/data").toUtf8());
        QVERIFY(QDir().mkpath(m_root.path() + "/data"));
    }

    void createAndTrash() {
        FileManagerService service;
        const auto folder = service.createDirectory(m_root.path(), "Folder");
        QVERIFY2(folder.value("ok").toBool(), qPrintable(folder.value("error").toString()));
        const auto folderPath = folder.value("path").toString();
        QVERIFY(QFileInfo(folderPath).isDir());

        const auto file = service.createFile(folderPath, "note.txt");
        QVERIFY2(file.value("ok").toBool(), qPrintable(file.value("error").toString()));
        const auto filePath = file.value("path").toString();
        QVERIFY(QFileInfo(filePath).isFile());
        QVERIFY(!service.createFile(folderPath, "note.txt").value("ok").toBool());
        QVERIFY(!service.createDirectory(folderPath, "../outside").value("ok").toBool());

        const auto trashed = service.moveToTrash(filePath);
        QVERIFY2(trashed.value("ok").toBool(), qPrintable(trashed.value("error").toString()));
        QVERIFY(!QFileInfo::exists(filePath));

        const auto emptyFolder = service.createDirectory(folderPath, "Discard me");
        QVERIFY(emptyFolder.value("ok").toBool());
        const auto folderTrashed = service.moveToTrash(emptyFolder.value("path").toString());
        QVERIFY2(folderTrashed.value("ok").toBool(), qPrintable(folderTrashed.value("error").toString()));
        QVERIFY(!QFileInfo::exists(emptyFolder.value("path").toString()));
    }

    void bookmarksPersist() {
        const auto path = m_root.path() + "/Folder";
        FileManagerService first;
        QVERIFY(first.addBookmark(path).value("ok").toBool());
        QCOMPARE(first.bookmarks(), QStringList{path});

        FileManagerService second;
        QCOMPARE(second.bookmarks(), QStringList{path});
        QVERIFY(second.removeBookmark(path).value("ok").toBool());

        FileManagerService third;
        QVERIFY(third.bookmarks().isEmpty());
    }

  private:
    QTemporaryDir m_root;
};

QTEST_GUILESS_MAIN(FileManagerServiceTest)
#include "FileManagerServiceTest.moc"
