import QtQuick
import QtTest
import Quickshell
import qs.services.music

ShellRoot {
    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null

    NavidromeProvider {
        id: provider
        enabled: true
        serverUrl: "http://127.0.0.1:18999"
        username: "test"
    }

    PanelWindow {
        screen: targetScreen
        anchors.top: true
        anchors.left: true
        implicitWidth: 1
        implicitHeight: 1
        color: "transparent"

        TestCase {
            name: "NavidromeProvider"
            when: true
            property bool validated: false

            function test_libraryRoutes() {
                verify(!provider.authorize({
                    password: ""
                }));
                compare(provider.connected, false);
                verify(provider.error.length > 0);
                verify(provider.authorize({
                    password: "test"
                }));
                tryCompare(provider, "connected", true);
                tryCompare(provider, "busy", false);
                compare(provider.playlists.length, 1);
                compare(provider.albums.length, 1);
                compare(provider.tracks.length, 1);
                compare(provider.tracks[0].id, "s1");
                verify(provider.streamUrl("s1").includes("/rest/stream.view?"));

                verify(provider.showPlaylist("p1"));
                tryCompare(provider, "busy", false);
                compare(provider.view, "playlist");
                compare(provider.tracks[0].title, "Test Track");

                verify(provider.showAlbum("a1"));
                tryCompare(provider, "busy", false);
                compare(provider.view, "album");
                compare(provider.tracks[0].id, "s1");

                verify(provider.searchTracks("test"));
                tryCompare(provider, "busy", false);
                compare(provider.view, "search");
                compare(provider.tracks[0].id, "s1");

                verify(provider.showSongs());
                compare(provider.view, "songs");
                compare(provider.tracks[0].id, "s1");

                verify(MusicPlaybackService.start(provider, provider.tracks, 0));
                compare(MusicPlaybackService.hasTrack, true);
                compare(MusicPlaybackService.trackTitle, "Test Track");
                tryCompare(MusicPlaybackService, "isPlaying", true);
                tryCompare(MusicPlaybackService, "isPlaying", false, 5000);
                MusicPlaybackService.stop();
                compare(MusicPlaybackService.hasTrack, false);

                provider.disconnect();
                compare(provider.connected, false);
                compare(provider.tracks.length, 0);
                compare(provider.password, "");
                validated = true;
            }

            function cleanupTestCase() {
                console.log("Navidrome provider fixture:", validated ? "PASS" : "FAIL");
            }
        }
    }
}
