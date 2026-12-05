import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import qs.components
import qs.components.filepicker
import qs.components.scrolling
import qs.core
import qs.components.media
import qs.components.menus
import qs.services.wallpaper

Item {
    id: root

    property string mode: "files"
    property string initialPath: Quickshell.env("HOME") || "/"
    property string currentPath: normalizedPath(initialPath)
    property bool showHidden: false
    property int maximumSelection: 64
    property var selectedPaths: []
    property string externalError: ""
    property string internalError: ""
    readonly property string errorText: externalError.length > 0 ? externalError : internalError
    property bool busy: false
    property string busyLabel: "Working…"
    property string acceptLabel: ""
    property string suggestedName: ""
    property var fileFilters: []
    property int activeFilterIndex: 0
    property var choiceDefinitions: []
    property var selectedChoices: ({})
    property var suggestedFiles: []
    property bool confirmOverwrite: false
    property bool locationEditing: false
    property string locationValue: ""
    readonly property bool saveMode: mode === "save"
    readonly property bool directoryMode: mode === "directory" || mode === "save-files"
    readonly property bool wallpaperMode: mode === "wallpaper"
    signal accepted(var paths)
    signal canceled

    Component.onCompleted: {
        const values = {};
        for (const choice of choiceDefinitions)
            values[choice.id] = choice.selected || (choice.items.length > 0 ? choice.items[0].id : "false");
        selectedChoices = values;
    }

    function chooseValue(id, value) {
        selectedChoices = Object.assign({}, selectedChoices, {
            [id]: value
        });
    }

    function editLocation() {
        locationValue = currentPath;
        locationEditing = true;
        Qt.callLater(() => {
            locationLoader.item?.forceActiveFocus();
            locationLoader.item?.selectAll();
        });
    }

    function normalizedPath(value) {
        let path = String(value || "").trim();
        if (path.startsWith("file://")) {
            try {
                path = decodeURIComponent(path.slice(7));
            } catch (exception) {
                return "/";
            }
        }
        path = path.replace(/\/+$/, "");
        return path.length > 0 ? path : "/";
    }

    function parentPath() {
        if (currentPath === "/")
            return "/";
        const separator = currentPath.lastIndexOf("/");
        return separator <= 0 ? "/" : currentPath.slice(0, separator);
    }

    function enter(path) {
        currentPath = normalizedPath(path);
        internalError = "";
        selectedPaths = [];
        confirmOverwrite = false;
        locationEditing = false;
    }

    function selected(path) {
        return selectedPaths.indexOf(path) >= 0;
    }

    function toggle(path) {
        const normalized = normalizedPath(path);
        if (maximumSelection === 1) {
            selectedPaths = selected(normalized) ? [] : [normalized];
            internalError = "";
            return;
        }
        const index = selectedPaths.indexOf(normalized);
        if (index >= 0) {
            const next = selectedPaths.slice();
            next.splice(index, 1);
            selectedPaths = next;
            internalError = "";
            return;
        }
        if (selectedPaths.length >= maximumSelection) {
            internalError = "Select up to " + maximumSelection + " files at once";
            return;
        }
        selectedPaths = selectedPaths.concat([normalized]);
        internalError = "";
    }

    function acceptCurrent() {
        if (busy)
            return;
        if (saveMode) {
            const name = String(suggestedName || "").trim();
            if (name.length === 0 || name === "." || name === ".." || name.includes("/")) {
                internalError = "Enter a file name";
                return;
            }
            const destination = currentPath === "/" ? "/" + name : currentPath + "/" + name;
            if (allEntries.status !== FolderListModel.Ready) {
                internalError = "Folder is still opening";
                return;
            }
            let existing = false;
            for (let index = 0; index < allEntries.count; index++) {
                if (allEntries.get(index, "fileName") === name) {
                    existing = true;
                    break;
                }
            }
            if (existing && !confirmOverwrite) {
                confirmOverwrite = true;
                internalError = "A file with this name already exists";
                return;
            }
            accepted([destination]);
            return;
        }
        if (directoryMode) {
            accepted([currentPath]);
            return;
        }
        if (selectedPaths.length === 0) {
            internalError = "Select at least one file";
            return;
        }
        accepted(selectedPaths.slice());
    }

    FolderListModel {
        id: entries
        folder: LocalUrl.fromPath(root.currentPath)
        showDirs: true
        showFiles: !root.directoryMode
        showDotAndDotDot: false
        showHidden: root.showHidden
        nameFilters: root.wallpaperMode ? WallpaperCatalogService.candidateExtensions.map(extension => "*." + extension) : root.fileFilters.length > 0 ? root.fileFilters[Math.max(0, Math.min(root.activeFilterIndex, root.fileFilters.length - 1))].patterns : []
        sortField: FolderListModel.Name
        sortReversed: false
    }

    Shortcut {
        sequence: "Ctrl+L"
        onActivated: root.editLocation()
    }

    FolderListModel {
        id: allEntries
        folder: LocalUrl.fromPath(root.currentPath)
        showDirs: root.saveMode
        showFiles: root.saveMode
        showHidden: true
        showDotAndDotDot: false
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            GlyphButton {
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
                glyph: "chevronLeft"
                accessibleName: "Go to parent folder"
                enabled: root.currentPath !== "/"
                opacity: enabled ? 1 : 0.4
                onActivated: root.enter(root.parentPath())
            }

            Text {
                Layout.fillWidth: true
                visible: !root.locationEditing
                text: root.currentPath
                elide: Text.ElideMiddle
                color: Theme.textPrimary
                font.family: Design.fontMono
                font.pixelSize: Design.typeLabel

                TapHandler {
                    onTapped: root.editLocation()
                }
            }

            Loader {
                id: locationLoader
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                active: root.locationEditing
                visible: root.locationEditing
                sourceComponent: TextField {
                    id: locationField
                    text: root.locationValue
                    selectByMouse: true
                    font.family: Design.fontMono
                    font.pixelSize: Design.typeLabel
                    color: Theme.textPrimary
                    background: Rectangle {
                        radius: Design.radiusControl
                        color: Theme.interactionHover
                        border.color: locationField.activeFocus ? Theme.focusRing : Theme.separator
                    }
                    onAccepted: root.enter(text)
                    Keys.onEscapePressed: root.locationEditing = false
                }
            }

            PickerButton {
                label: root.showHidden ? "Hide Hidden" : "Show Hidden"
                onActivated: root.showHidden = !root.showHidden
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            SmoothScrollBehavior {
                target: entryList
            }
            ListView {
                id: entryList
                anchors.fill: parent
                clip: true
                spacing: 5
                model: entries
                boundsBehavior: Flickable.StopAtBounds
                reuseItems: true
                ScrollBar.vertical: MinimalScrollBar {}

                delegate: Rectangle {
                    id: entryRow
                    required property string fileName
                    required property url fileUrl
                    required property bool fileIsDir
                    readonly property string path: root.normalizedPath(fileUrl)
                    readonly property bool chosen: !fileIsDir && root.selected(path)
                    readonly property var media: root.wallpaperMode && !fileIsDir ? WallpaperProbeService.recordFor(path) : null
                    readonly property bool selectableMedia: !root.wallpaperMode || fileIsDir || (media?.state === "ready" ? WallpaperRenderSupportService.supported(media) : WallpaperCatalogService.isSupported(path))
                    function activate() {
                        if (fileIsDir)
                            root.enter(path);
                        else if (selectableMedia)
                            root.toggle(path);
                    }
                    width: Math.max(0, entryList.width - 10)
                    height: root.wallpaperMode && !fileIsDir ? 60 : 40
                    activeFocusOnTab: selectableMedia
                    radius: Design.radiusControl
                    color: chosen ? Theme.fillSelected : rowHover.hovered ? Theme.fillElevated : "transparent"
                    border.width: activeFocus || chosen ? 1 : 0
                    border.color: activeFocus ? Theme.focusRing : Theme.separatorStrong
                    opacity: selectableMedia ? 1 : 0.45
                    Accessible.role: Accessible.Button
                    Accessible.name: fileName + (fileIsDir ? ", folder" : chosen ? ", selected" : "")

                    Component.onCompleted: if (root.wallpaperMode && !fileIsDir)
                        WallpaperProbeService.enqueue(path)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 10
                        spacing: 10

                        Item {
                            Layout.preferredWidth: root.wallpaperMode && !entryRow.fileIsDir ? 52 : 17
                            Layout.preferredHeight: root.wallpaperMode && !entryRow.fileIsDir ? 48 : 17

                            Image {
                                anchors.fill: parent
                                visible: root.wallpaperMode && !entryRow.fileIsDir && WallpaperCatalogService.isSupported(entryRow.path)
                                source: visible ? LocalUrl.fromPath(entryRow.path) : ""
                                sourceSize.width: 104
                                sourceSize.height: 96
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                clip: true
                            }

                            MediaThumbnail {
                                anchors.fill: parent
                                visible: root.wallpaperMode && !entryRow.fileIsDir && !WallpaperCatalogService.isSupported(entryRow.path)
                                record: entryRow.media
                                cornerRadius: Design.space4
                            }

                            IslandGlyph {
                                anchors.centerIn: parent
                                visible: !root.wallpaperMode || entryRow.fileIsDir
                                name: entryRow.fileIsDir ? "folder" : "document"
                                glyphColor: entryRow.chosen || rowHover.hovered ? Theme.accent : Theme.textSecondary
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: entryRow.fileName
                            elide: Text.ElideRight
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: root.wallpaperMode && !entryRow.fileIsDir ? Design.typeBody : Design.typeLabel
                        }
                        IslandGlyph {
                            visible: entryRow.fileIsDir
                            name: "chevronRight"
                            glyphColor: Theme.textSecondary
                            Layout.preferredWidth: 17
                            Layout.preferredHeight: 17
                        }
                        IslandGlyph {
                            visible: entryRow.chosen
                            name: "checkmark"
                            glyphColor: Theme.accent
                            Layout.preferredWidth: 17
                            Layout.preferredHeight: 17
                        }
                    }

                    HoverHandler {
                        id: rowHover
                    }
                    TapHandler {
                        onTapped: entryRow.activate()
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                            entryRow.activate();
                            event.accepted = true;
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: entries.status === FolderListModel.Ready && entries.count === 0
                    text: root.directoryMode ? "No folders here" : "No files here"
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeLabel
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.saveMode || root.fileFilters.length > 0
            spacing: Design.space8

            Loader {
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                active: root.saveMode
                visible: root.saveMode
                sourceComponent: TextField {
                    id: saveNameField
                    text: root.suggestedName
                    placeholderText: "File name"
                    selectByMouse: true
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                    color: Theme.textPrimary
                    placeholderTextColor: Theme.textTertiary
                    background: Rectangle {
                        radius: Design.radiusControl
                        color: Theme.interactionHover
                        border.color: saveNameField.activeFocus ? Theme.focusRing : Theme.separator
                    }
                    onTextEdited: {
                        root.suggestedName = text;
                        root.confirmOverwrite = false;
                        root.internalError = "";
                    }
                    onAccepted: root.acceptCurrent()
                }
            }

            PickerButton {
                id: filterButton
                visible: root.fileFilters.length > 0
                label: root.fileFilters.length > 0 ? root.fileFilters[root.activeFilterIndex].name : ""
                onActivated: filterMenu.openFor(filterButton, 0, filterButton.height + Design.space4)

                ContextMenu {
                    id: filterMenu
                    actions: root.fileFilters.map((filter, index) => ({
                                id: String(index),
                                label: filter.name
                            }))
                    preferredIndex: root.activeFilterIndex
                    onActionTriggered: actionId => {
                        root.activeFilterIndex = Number(actionId);
                        root.selectedPaths = [];
                    }
                }
            }
        }

        Repeater {
            model: root.choiceDefinitions

            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: Design.space8

                Text {
                    Layout.fillWidth: true
                    text: modelData.label
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeLabel
                    elide: Text.ElideRight
                }

                PickerButton {
                    id: choiceButton
                    readonly property var choice: parent.modelData
                    label: {
                        const selected = root.selectedChoices[choice.id];
                        const option = choice.items.find(item => item.id === selected);
                        return option ? option.label : selected === "true" ? "On" : "Off";
                    }
                    onActivated: {
                        if (choice.items.length === 0)
                            root.chooseValue(choice.id, root.selectedChoices[choice.id] === "true" ? "false" : "true");
                        else
                            choiceMenu.openFor(choiceButton, 0, choiceButton.height + Design.space4);
                    }

                    ContextMenu {
                        id: choiceMenu
                        actions: choiceButton.choice.items.map(item => ({
                                    id: item.id,
                                    label: item.label
                                }))
                        onActionTriggered: actionId => root.chooseValue(choiceButton.choice.id, actionId)
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: root.errorText.length > 0 ? root.errorText : root.saveMode ? "" : root.mode === "save-files" ? root.suggestedFiles.length + " files" : root.directoryMode ? "" : root.wallpaperMode ? root.selectedPaths.length > 0 ? root.selectedPaths.length + (root.selectedPaths.length === 1 ? " wallpaper selected" : " wallpapers selected") : "" : root.selectedPaths.length > 1 ? root.selectedPaths.length + " selected" : ""
                color: root.errorText.length > 0 ? Theme.danger : Theme.textSecondary
                elide: Text.ElideRight
                font.family: Design.fontText
                font.pixelSize: Design.typeLabel
            }
            PickerButton {
                label: "Cancel"
                onActivated: root.canceled()
            }
            PickerButton {
                label: root.acceptLabel.length > 0 ? root.acceptLabel : root.saveMode ? root.confirmOverwrite ? "Replace" : "Save" : root.directoryMode ? "Use This Folder" : root.wallpaperMode ? "Use Wallpaper" : root.busy ? root.busyLabel : root.selectedPaths.length > 0 ? "Import " + root.selectedPaths.length : "Import"
                primary: true
                enabled: !root.busy && (!root.wallpaperMode || root.selectedPaths.length > 0)
                onActivated: root.acceptCurrent()
            }
        }
    }
}
