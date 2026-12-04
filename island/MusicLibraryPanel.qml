import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.components
import qs.components.scrolling
import qs.core
import qs.services.music
import qs.services.controlcenter
import qs.services.settings

Item {
    id: root

    required property string screenName
    property var library: MusicLibraryService
    property string collectionView: "songs"
    readonly property var provider: library.activeProvider
    readonly property var collections: collectionView === "playlists" ? library.playlists : library.albums
    readonly property bool browsingTracks: collectionView === "songs" || library.view !== "songs"
    readonly property string selectedCollectionTitle: collections.find(item => item.id === library.selectedCollectionId)?.title || ""

    function openSettings() {
        if (ControlCenterService.openItem("settings", screenName))
            SettingsService.openCategory("music_sources", screenName);
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Design.space8

        RowLayout {
            Layout.fillWidth: true
            spacing: Design.space4

            GlyphButton {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                visible: root.collectionView !== "songs" && root.library.view !== "songs"
                glyph: "chevronLeft"
                accessibleName: "Back to " + root.collectionView
                onActivated: root.library.showSongs()
            }

            Text {
                Layout.fillWidth: true
                text: root.selectedCollectionTitle || root.provider?.displayName || "Music library"
                color: Theme.textPrimary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            GlyphButton {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                glyph: "refresh"
                accessibleName: "Refresh music library"
                visible: root.library.connected
                enabled: !root.library.busy
                onActivated: root.library.refreshLibrary()
            }
        }

        SegmentedPageBar {
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            visible: root.library.connected
            pages: [
                {
                    id: "songs",
                    label: "Songs"
                },
                {
                    id: "playlists",
                    label: "Playlists"
                },
                {
                    id: "albums",
                    label: "Albums"
                }
            ]
            currentPage: root.collectionView
            onPageSelected: pageId => {
                root.collectionView = pageId;
                root.library.showSongs();
            }
        }

        TextField {
            id: searchField
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            visible: root.library.connected
            placeholderText: "Search tracks"
            selectByMouse: true
            color: Theme.textPrimary
            placeholderTextColor: Theme.textTertiary
            font.family: Design.fontText
            font.pixelSize: Design.typeBody
            background: Rectangle {
                radius: Design.radiusControl
                color: Theme.interactionHover
                border.color: searchField.activeFocus ? Theme.accent : Theme.separator
            }
            onAccepted: {
                root.collectionView = "songs";
                root.library.searchTracks(text);
            }
        }

        HighlightableSurface {
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            visible: !root.library.connected || root.library.error.length > 0
            baseColor: "transparent"
            accessibleName: root.library.error || "Open Music Sources settings"
            onSurfaceActivated: root.openSettings()

            Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                text: root.library.error || (root.library.enabled ? "Connect in Music Sources settings" : "Enable a source in Music Sources settings")
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                wrapMode: Text.Wrap
            }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.library.connected
            clip: true
            model: root.browsingTracks ? root.library.tracks : root.collections
            spacing: Design.space4
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: MinimalScrollBar {}
            SmoothScrollBehavior {
                target: list
            }

            delegate: HighlightableSurface {
                required property var modelData
                width: list.width
                height: 44
                baseColor: "transparent"
                cornerRadius: Design.radiusControl
                accessibleName: root.browsingTracks ? "Play " + modelData.title : "Open " + modelData.title
                onSurfaceActivated: root.browsingTracks ? root.library.playTrack(modelData.id) : root.collectionView === "playlists" ? root.library.showPlaylist(modelData.id) : root.library.showAlbum(modelData.id)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Design.space8
                    anchors.rightMargin: Design.space8
                    spacing: Design.space8

                    Text {
                        Layout.fillWidth: true
                        text: modelData.title
                        color: Theme.textPrimary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                        elide: Text.ElideRight
                    }

                    Text {
                        text: root.browsingTracks ? modelData.artist || "" : modelData.count > 0 ? String(modelData.count) : ""
                        color: Theme.textTertiary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeLabel
                        elide: Text.ElideRight
                        Layout.maximumWidth: 160
                    }
                }
            }
        }

        Item {
            Layout.fillHeight: true
            visible: !root.library.connected
        }
    }
}
