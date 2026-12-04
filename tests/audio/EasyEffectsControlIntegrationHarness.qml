import QtQuick
import Quickshell
import qs.services.audio

ShellRoot {
    id: root

    property string stage: "waiting"
    property var originalChain: []
    property var originalExclusions: []
    property string addedInstance: ""

    function snapshot() {
        return EasyEffectsService.snapshot();
    }

    function fail(reason) {
        console.error("EasyEffects control integration: FAIL", reason);
        EasyEffectsService.setConsumer("control-integration-harness", false);
        Qt.quit();
    }

    function invoke(result, nextStage) {
        if (!result.accepted) {
            fail(nextStage + ":" + result.code);
            return;
        }
        stage = nextStage;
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
            if (!result.accepted && root.stage !== "waiting") {
                root.fail(result.code);
                return;
            }
            if (root.stage === "adding" && result.kind === "add-effect") {
                root.addedInstance = result.instance;
                const after = root.snapshot().chains.output.map(item => item.instance);
                if (after.length !== root.originalChain.length + 1 || !after.includes(root.addedInstance)) {
                    root.fail("add-readback");
                    return;
                }
                root.invoke(EasyEffectsService.moveEffect("output", root.addedInstance, 0), "moving");
            } else if (root.stage === "moving" && result.kind === "move-effect") {
                const after = root.snapshot().chains.output.map(item => item.instance);
                if (after[0] !== root.addedInstance) {
                    root.fail("move-readback");
                    return;
                }
                root.invoke(EasyEffectsService.addExclusion("output", "Quickshell Control Test"), "excluding");
            } else if (root.stage === "excluding" && result.kind === "add-exclusion") {
                if (!root.snapshot().control.exclusions.output.includes("Quickshell Control Test")) {
                    root.fail("exclusion-add-readback");
                    return;
                }
                root.invoke(EasyEffectsService.removeExclusion("output", "Quickshell Control Test"), "unexcluding");
            } else if (root.stage === "unexcluding" && result.kind === "remove-exclusion") {
                if (root.snapshot().control.exclusions.output.includes("Quickshell Control Test")) {
                    root.fail("exclusion-remove-readback");
                    return;
                }
                root.invoke(EasyEffectsService.removeEffect("output", root.addedInstance), "removing");
            } else if (root.stage === "removing" && result.kind === "remove-effect") {
                const chain = root.snapshot().chains.output.map(item => item.instance);
                const exclusions = root.snapshot().control.exclusions.output;
                if (JSON.stringify(chain) !== JSON.stringify(root.originalChain) || JSON.stringify(exclusions) !== JSON.stringify(root.originalExclusions)) {
                    root.fail("restore-readback");
                    return;
                }
                console.log("EasyEffects control integration: PASS");
                EasyEffectsService.setConsumer("control-integration-harness", false);
                Qt.quit();
            }
        }
    }

    Timer {
        interval: 100
        running: root.stage === "waiting"
        repeat: true
        onTriggered: {
            const state = root.snapshot();
            if (!state.control.ready)
                return;
            root.originalChain = state.chains.output.map(item => item.instance);
            root.originalExclusions = state.control.exclusions.output.slice();
            root.invoke(EasyEffectsService.addEffect("output", "filter"), "adding");
        }
    }

    Timer {
        interval: 15000
        running: true
        onTriggered: root.fail("timeout:" + root.stage)
    }

    Component.onCompleted: EasyEffectsService.setConsumer("control-integration-harness", true)
}
