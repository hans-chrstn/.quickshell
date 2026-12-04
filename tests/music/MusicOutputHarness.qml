import QtQuick
import Quickshell
import qs.services.music

ShellRoot {
    id: root
    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null
    property bool started: false

    NavidromeProvider {
        id: provider
        enabled: true
        serverUrl: "http://127.0.0.1:18999"
        username: "test"
        onTracksChanged: if (tracks.length > 0 && !root.started) {
            root.started = MusicPlaybackService.start(provider, tracks, 0);
            console.log("Music output fixture:", JSON.stringify(MusicPlaybackService.snapshot()));
        }
        Component.onCompleted: authorize({
            password: "test"
        })
    }

    PanelWindow {
        screen: root.targetScreen
        anchors.top: true
        anchors.left: true
        implicitWidth: 1
        implicitHeight: 1
        color: "transparent"
    }
}
