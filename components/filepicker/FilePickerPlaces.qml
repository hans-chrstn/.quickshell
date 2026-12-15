import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtCore
import Qt.labs.folderlistmodel
import Quickshell
import InspireFileManager
import qs.components
import qs.components.scrolling
import qs.core

Item {
    id: root

    property string currentPath: ""
    signal navigate(string path)
    signal operationFailed(string message)

    readonly property string homePath: Quickshell.env("HOME") || localPath(StandardPaths.writableLocation(StandardPaths.HomeLocation))

    function localPath(value) {
        const raw = String(value || "");
        if (!raw.startsWith("file://"))
            return raw;
        try {
            return decodeURIComponent(raw.slice(7));
        } catch (error) {
            return "";
        }
    }

    readonly property var places: {
        const candidates = [
            {
                label: "Home",
                path: homePath,
                glyph: "home"
            },
            {
                label: "Desktop",
                path: localPath(StandardPaths.writableLocation(StandardPaths.DesktopLocation)),
                glyph: "monitor"
            },
            {
                label: "Documents",
                path: localPath(StandardPaths.writableLocation(StandardPaths.DocumentsLocation)),
                glyph: "document"
            },
            {
                label: "Downloads",
                path: localPath(StandardPaths.writableLocation(StandardPaths.DownloadLocation)),
                glyph: "download"
            },
            {
                label: "Pictures",
                path: localPath(StandardPaths.writableLocation(StandardPaths.PicturesLocation)),
                glyph: "camera"
            },
            {
                label: "Music",
                path: localPath(StandardPaths.writableLocation(StandardPaths.MusicLocation)),
                glyph: "music"
            },
            {
                label: "Videos",
                path: localPath(StandardPaths.writableLocation(StandardPaths.MoviesLocation)),
                glyph: "play"
            },
            {
                label: "Computer",
                path: "/",
                glyph: "folder"
            }
        ];
        const seen = new Set();
        const available = new Set();
        const ready = homeFolders.status === FolderListModel.Ready;
        if (ready) {
            for (let index = 0; index < homeFolders.count; index++)
                available.add(String(homeFolders.get(index, "filePath")));
        }
        return candidates.filter(place => {
            if (!place.path || seen.has(place.path))
                return false;
            if (place.path !== homePath && place.path !== "/" && place.path.startsWith(homePath + "/") && !place.path.slice(homePath.length + 1).includes("/") && (!ready || !available.has(place.path)))
                return false;
            seen.add(place.path);
            return true;
        });
    }

    readonly property string activePath: {
        let result = "";
        const candidates = places.concat(Array.from(FileManagerService.bookmarks).map(path => ({
                    path: path
                })));
        for (const place of candidates) {
            if (currentPath === place.path || (place.path !== "/" && currentPath.startsWith(place.path + "/"))) {
                if (place.path.length > result.length)
                    result = place.path;
            }
        }
        return result || "/";
    }
    readonly property bool currentIsStandard: places.some(place => place.path === currentPath)
    readonly property bool currentIsBookmarked: Array.from(FileManagerService.bookmarks).includes(currentPath)

    FolderListModel {
        id: homeFolders
        folder: StandardPaths.writableLocation(StandardPaths.HomeLocation)
        showDirs: true
        showFiles: false
        showHidden: true
        showDotAndDotDot: false
    }

    Flickable {
        id: placesScroll
        anchors.fill: parent
        contentWidth: width
        contentHeight: placeColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: MinimalScrollBar {}

        SmoothScrollBehavior {
            target: placesScroll
        }

        ColumnLayout {
            id: placeColumn
            width: placesScroll.width
            spacing: Design.space4

            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: Design.space8

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: Design.space12
                    text: "Places"
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeDialogBody
                    font.weight: Font.DemiBold
                }

                GlyphButton {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    glyph: "bookmark"
                    accessibleName: "Bookmark current folder"
                    enabled: root.currentPath.length > 0 && !root.currentIsStandard && !root.currentIsBookmarked
                    opacity: enabled ? 1 : 0.4
                    onActivated: {
                        const result = FileManagerService.addBookmark(root.currentPath);
                        if (!result.ok)
                            root.operationFailed(result.error);
                    }
                }
            }

            Repeater {
                model: root.places

                Rectangle {
                    id: placeRow
                    required property var modelData
                    readonly property bool selected: root.activePath === modelData.path

                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    radius: Design.radiusControl
                    color: selected ? Theme.fillSelected : hover.hovered ? Theme.fillElevated : "transparent"
                    border.width: activeFocus ? 1 : 0
                    border.color: Theme.focusRing
                    activeFocusOnTab: true

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Design.space12
                        anchors.rightMargin: Design.space8
                        spacing: Design.space12

                        IslandGlyph {
                            name: placeRow.modelData.glyph
                            glyphColor: placeRow.selected ? Theme.accent : Theme.textSecondary
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20
                        }

                        Text {
                            Layout.fillWidth: true
                            text: placeRow.modelData.label
                            elide: Text.ElideRight
                            color: placeRow.selected ? Theme.textPrimary : Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeDialogBody
                            font.weight: placeRow.selected ? Font.Medium : Font.Normal
                        }
                    }

                    HoverHandler {
                        id: hover
                    }

                    TapHandler {
                        onTapped: root.navigate(placeRow.modelData.path)
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                            root.navigate(placeRow.modelData.path);
                            event.accepted = true;
                        }
                    }

                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.label
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.leftMargin: Design.space12
                Layout.topMargin: Design.space12
                Layout.bottomMargin: Design.space4
                visible: FileManagerService.bookmarks.length > 0
                text: "Bookmarks"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                font.weight: Font.DemiBold
            }

            Repeater {
                model: FileManagerService.bookmarks

                Rectangle {
                    id: bookmarkRow
                    required property string modelData
                    readonly property bool selected: root.activePath === modelData

                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    radius: Design.radiusControl
                    color: selected ? Theme.fillSelected : bookmarkHover.hovered ? Theme.fillElevated : "transparent"
                    border.width: activeFocus ? 1 : 0
                    border.color: Theme.focusRing
                    activeFocusOnTab: true

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Design.space12
                        spacing: Design.space8

                        IslandGlyph {
                            name: "folder"
                            glyphColor: bookmarkRow.selected ? Theme.accent : Theme.textSecondary
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20
                        }

                        Text {
                            Layout.fillWidth: true
                            text: bookmarkRow.modelData.slice(bookmarkRow.modelData.lastIndexOf("/") + 1) || bookmarkRow.modelData
                            elide: Text.ElideRight
                            color: bookmarkRow.selected ? Theme.textPrimary : Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeDialogBody
                        }

                        GlyphButton {
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 32
                            glyph: "close"
                            accessibleName: "Remove bookmark " + bookmarkRow.modelData
                            onActivated: {
                                const result = FileManagerService.removeBookmark(bookmarkRow.modelData);
                                if (!result.ok)
                                    root.operationFailed(result.error);
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        anchors.rightMargin: 36
                        onClicked: root.navigate(bookmarkRow.modelData)
                    }

                    HoverHandler {
                        id: bookmarkHover
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                            root.navigate(bookmarkRow.modelData);
                            event.accepted = true;
                        }
                    }

                    Accessible.role: Accessible.Button
                    Accessible.name: bookmarkRow.modelData
                }
            }
        }
    }
}
