import QtQuick
import Quickshell
import qs.core
import qs.components
import qs.island

ShellRoot {
    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null

    QtObject {
        id: provider
        property string displayName: "Navidrome"
    }

    QtObject {
        id: fixtureLibrary
        property var activeProvider: provider
        property bool enabled: true
        property bool connected: true
        property bool busy: false
        property string error: ""
        property string view: "songs"
        property string selectedCollectionId: ""
        property var playlists: [
            {
                id: "p1",
                title: "Evening",
                count: 3
            }
        ]
        property var albums: [
            {
                id: "a1",
                title: "Blue Hour",
                artist: "Test Artist",
                count: 3
            }
        ]
        property var tracks: [
            {
                id: "s1",
                title: "A Slow Start",
                artist: "Test Artist"
            },
            {
                id: "s2",
                title: "Turning Point",
                artist: "Test Artist"
            },
            {
                id: "s3",
                title: "After Dark",
                artist: "Test Artist"
            }
        ]

        function showSongs() {
            view = "songs";
            selectedCollectionId = "";
            return true;
        }
        function showPlaylist(id) {
            view = "playlist";
            selectedCollectionId = id;
            return true;
        }
        function showAlbum(id) {
            view = "album";
            selectedCollectionId = id;
            return true;
        }
        function searchTracks(query) {
            view = "search";
            return true;
        }
        function refreshLibrary() {
            return true;
        }
        function playTrack(id) {
            return true;
        }
    }

    PanelWindow {
        screen: targetScreen
        anchors.top: true
        anchors.left: true
        margins.top: 20
        margins.left: 650
        implicitWidth: 620
        implicitHeight: 420
        color: "transparent"
        aboveWindows: true

        GlassCard {
            anchors.fill: parent
            cornerRadius: Design.radiusPanel

            MusicLibraryPanel {
                anchors.fill: parent
                anchors.margins: Design.space20
                screenName: "DP-1"
                library: fixtureLibrary
            }
        }
    }
}
