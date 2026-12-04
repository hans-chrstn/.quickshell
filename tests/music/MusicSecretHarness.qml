import QtQuick
import Quickshell
import qs.services.music

ShellRoot {
    id: root

    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null
    readonly property string record: JSON.stringify({
        serverUrl: "https://example.invalid",
        username: "test",
        password: "test-secret"
    })
    property int phase: 0

    function fail(reason) {
        console.error("Music secret fixture: FAIL", reason);
        Qt.quit();
    }

    PanelWindow {
        screen: root.targetScreen
        anchors.top: true
        anchors.left: true
        implicitWidth: 1
        implicitHeight: 1
        color: "transparent"
    }

    Connections {
        target: MusicSecretService

        function onStored(success) {
            if (!success || !MusicSecretService.lookup()) {
                root.fail("store");
                return;
            }
            root.phase = 1;
        }

        function onLookedUp(secret) {
            if (root.phase === 1) {
                if (secret !== root.record || !MusicSecretService.clear()) {
                    root.fail("restore");
                    return;
                }
                root.phase = 2;
            } else if (root.phase === 3) {
                if (secret !== "") {
                    root.fail("remove");
                    return;
                }
                console.log("Music secret fixture: PASS");
                Qt.quit();
            }
        }

        function onCleared(success) {
            if (!success || !MusicSecretService.lookup()) {
                root.fail("clear");
                return;
            }
            root.phase = 3;
        }
    }

    Timer {
        interval: 12000
        running: true
        onTriggered: root.fail("timeout")
    }

    Component.onCompleted: {
        MusicSecretService.slotId = "navidrome-credential-test";
        if (!MusicSecretService.available || !MusicSecretService.store(record))
            fail("unavailable");
    }
}
