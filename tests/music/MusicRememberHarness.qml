import QtQuick
import Quickshell
import qs.services.config
import qs.services.music

ShellRoot {
    id: root

    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null
    readonly property bool restorePhase: Quickshell.env("QS_MUSIC_TEST_PHASE") === "restore"

    function fail(reason) {
        console.error("Music remember fixture: FAIL", reason);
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

    Loader {
        id: integration
        active: false
        sourceComponent: Item {
            id: integrationRoot
            function start() {
                if (!ConfigService.loaded)
                    return;
                if (root.restorePhase)
                    return;
                ConfigService.setSetting("navidromeUrl", "http://127.0.0.1:18999");
                ConfigService.setSetting("navidromeUsername", "test");
                ConfigService.setSetting("navidromeEnabled", true);
                ConfigService.setSetting("navidromeRememberPassword", true);
                if (!MusicLibraryService.authorize({
                    password: "test"
                }))
                    root.fail("authorize");
            }

            Connections {
                target: ConfigService
                function onLoadedChanged() {
                    integrationRoot.start();
                }
            }

            Connections {
                target: MusicLibraryService
                function onConnectedChanged() {
                    if (!MusicLibraryService.connected)
                        return;
                    if (root.restorePhase) {
                        console.log("Music remember fixture: RESTORE PASS");
                        ConfigService.setSetting("navidromeRememberPassword", false);
                    }
                }
            }

            Connections {
                target: MusicSecretService
                function onStored(success) {
                    if (!success) {
                        root.fail("store");
                        return;
                    }
                    if (!root.restorePhase) {
                        console.log("Music remember fixture: STORE PASS");
                        finishTimer.restart();
                    }
                }
                function onCleared(success) {
                    if (!success)
                        root.fail("clear");
                    else
                        Qt.quit();
                }
            }

            Timer {
                id: finishTimer
                interval: 800
                onTriggered: Qt.quit()
            }

            Component.onCompleted: start()
        }
    }

    Timer {
        interval: 12000
        running: true
        onTriggered: root.fail("timeout")
    }

    Component.onCompleted: {
        MusicSecretService.slotId = "navidrome-remember-test";
        integration.active = true;
    }
}
