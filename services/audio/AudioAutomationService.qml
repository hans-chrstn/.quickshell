pragma Singleton

import QtQuick
import Quickshell
import qs.services
import qs.services.audio
import qs.services.config
import qs.services.windows
import qs.services.contexts
import "AudioAutomationModel.js" as AutomationModel

Singleton {
    id: root

    property bool initialized: false
    property var previousMatches: ({})
    property var lastFireMs: ({})
    property string lastRuleId: ""
    property string lastOutcome: ""
    readonly property var rules: ConfigService.audioAutomationRules
    readonly property bool needsWindows: AutomationModel.requiresWindows(rules)
    readonly property bool needsDevices: AutomationModel.requiresDevices(rules)

    function syncDemand() {
        WindowService.setAutomationConsumer(needsWindows);
        AudioService.setInventoryConsumer("audio-automations", needsDevices);
        initialized = false;
        baselineTimer.restart();
    }

    function evaluate() {
        if (!ConfigService.loaded || needsDevices && !AudioService.inventoryLoaded)
            return;
        const next = ({});
        for (const rule of rules)
            next[rule.id] = rule.enabled && AutomationModel.matches(rule, WindowService.windows, AudioService.nodes);
        if (!initialized) {
            previousMatches = next;
            initialized = true;
            return;
        }
        const previous = previousMatches;
        previousMatches = next;
        const rule = AutomationModel.firstRisingRule(rules, previous, next, lastFireMs, Date.now());
        if (rule) {
            const scene = AudioService.scenes.find(item => item.id === rule.sceneId);
            if (!scene)
                return;
            lastFireMs = Object.assign({}, lastFireMs, {
                [rule.id]: Date.now()
            });
            lastRuleId = rule.id;
            if (rule.action === "apply") {
                const result = AudioService.activateAudioScene(scene.id);
                lastOutcome = result.accepted ? "Applied " + scene.name : result.message || "Scene could not be applied.";
            } else {
                const offered = DeviceHandoffService.offer({
                    kind: "audio",
                    key: rule.id,
                    sceneId: scene.id,
                    contextId: "",
                    title: scene.name,
                    detail: rule.name,
                    screenName: ScreenService.resolve("")
                }, true);
                lastOutcome = offered ? "Suggested " + scene.name : "Suggestion unavailable.";
            }
        }
    }

    function save(value) {
        const rule = AutomationModel.normalizedRule(value, AudioService.scenes);
        if (!rule || !ConfigService.loaded)
            return false;
        const next = rules.filter(item => item.id !== rule.id).concat([rule]);
        return next.length <= 16 && ConfigService.setAudioAutomationRules(next);
    }

    function remove(id) {
        if (!rules.some(rule => rule.id === id))
            return false;
        return ConfigService.setAudioAutomationRules(rules.filter(rule => rule.id !== id));
    }

    function snapshot() {
        return {
            rules: rules,
            initialized: initialized,
            needsWindows: needsWindows,
            needsDevices: needsDevices,
            lastRuleId: lastRuleId,
            lastOutcome: lastOutcome
        };
    }

    onRulesChanged: syncDemand()
    onNeedsWindowsChanged: syncDemand()
    onNeedsDevicesChanged: syncDemand()
    Component.onCompleted: syncDemand()

    Connections {
        target: ConfigService
        function onLoadedChanged() {
            root.syncDemand();
        }
    }

    Connections {
        target: WindowService
        function onWindowsChanged() {
            if (root.needsWindows)
                settleTimer.restart();
        }
    }

    Connections {
        target: AudioService
        function onNodesChanged() {
            if (root.needsDevices)
                settleTimer.restart();
        }
        function onInventoryLoadedChanged() {
            if (root.needsDevices)
                settleTimer.restart();
        }
    }

    Timer {
        id: baselineTimer
        interval: 500
        onTriggered: root.evaluate()
    }

    Timer {
        id: settleTimer
        interval: 180
        onTriggered: root.evaluate()
    }
}
