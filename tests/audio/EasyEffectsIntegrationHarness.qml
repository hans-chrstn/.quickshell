import QtQuick
import Quickshell
import qs.services.audio

ShellRoot {
    id: root

    property int phase: 0

    function fail(reason) {
        console.error("EasyEffects integration: FAIL", reason);
        EasyEffectsService.setConsumer("integration-harness", false);
        Qt.quit();
    }

    PanelWindow {
        screen: Quickshell.screens.find(screen => screen.name === "DP-1") || null
        anchors.top: true
        anchors.left: true
        implicitWidth: 1
        implicitHeight: 1
        color: "transparent"
    }

    Connections {
        target: EasyEffectsService

        function onResultOccurred(result) {
            if (!result.accepted) {
                root.fail(result.code);
                return;
            }
            if (root.phase === 0 && result.kind === "refresh") {
                const snapshot = EasyEffectsService.snapshot();
                if (snapshot.chains.input.length === 0 || snapshot.chains.output.length === 0) {
                    root.fail("chain-inventory");
                    return;
                }
                root.phase = 1;
                const read = EasyEffectsService.queryPlugin("input:equalizer#0");
                if (!read.accepted)
                    root.fail("query-rejected:" + read.code);
            } else if (root.phase === 1 && result.kind === "plugin-scan") {
                const values = EasyEffectsService.snapshot().selectedPluginValues;
                if (typeof values.inputGain !== "number") {
                    root.fail("property-read");
                    return;
                }
                root.phase = 2;
                const write = EasyEffectsService.setPluginProperty("input:equalizer#0", "inputGain", values.inputGain);
                if (!write.accepted)
                    root.fail("write-rejected:" + write.code);
            } else if (root.phase === 2 && result.kind === "plugin-property") {
                const snapshot = EasyEffectsService.snapshot();
                if (!snapshot.monitoringKnown || !snapshot.sharingKnown) {
                    root.fail("switch-read");
                    return;
                }
                root.phase = 3;
                const write = EasyEffectsService.setSwitch("monitoring", snapshot.monitoring);
                if (!write.accepted)
                    root.fail("switch-write-rejected:" + write.code);
            } else if (root.phase === 3 && result.kind === "switch") {
                console.log("EasyEffects integration: PASS", JSON.stringify(EasyEffectsService.snapshot().selectedPluginValues));
                EasyEffectsService.setConsumer("integration-harness", false);
                Qt.quit();
            }
        }
    }

    Timer {
        interval: 15000
        running: true
        onTriggered: root.fail("timeout")
    }

    Component.onCompleted: EasyEffectsService.setConsumer("integration-harness", true)
}
