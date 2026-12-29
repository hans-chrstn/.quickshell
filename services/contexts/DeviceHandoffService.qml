pragma Singleton

import QtQuick
import Quickshell
import qs.services
import qs.services.audio
import qs.services.config
import qs.services.session
import qs.services.contexts

Singleton {
    id: root

    property var suggestion: null
    property bool showing: false
    property var pending: null
    property var recentKeys: ({})
    property var knownScreens: []
    readonly property bool visible: showing && suggestion !== null && !LockController.locked
    readonly property string targetScreenName: suggestion?.screenName || ""

    function offer(candidate, force) {
        if (!candidate || LockController.locked)
            return false;
        const key = String(candidate.kind || "") + ":" + String(candidate.key || "");
        const now = Date.now();
        if (!force && now - Number(recentKeys[key] || 0) < 120000)
            return false;
        const retained = ({});
        for (const entry of Object.entries(recentKeys).filter(entry => now - Number(entry[1]) < 120000).slice(-30))
            retained[entry[0]] = entry[1];
        recentKeys = Object.assign(retained, {
            [key]: now
        });
        pending = candidate;
        settleTimer.restart();
        return true;
    }

    function dismiss() {
        pending = null;
        settleTimer.stop();
        showing = false;
        hideTimer.stop();
        clearTimer.restart();
    }

    function apply() {
        const item = suggestion;
        dismiss();
        if (!item)
            return false;
        if (item.contextId)
            return WorkspaceContextService.activate(item.contextId);
        return AudioService.activateAudioScene(item.sceneId).accepted === true;
    }

    function sceneForRule(rule) {
        return AudioService.scenes.find(scene => scene.id === rule?.sceneId) || null;
    }

    function offerScene(rule, screenName, force) {
        const scene = sceneForRule(rule);
        if (!scene)
            return false;
        const context = ConfigService.workspaceContexts.find(item => item.audioSceneId === scene.id) || null;
        return offer({
            kind: "audio",
            key: rule.deviceKey,
            sceneId: scene.id,
            contextId: context?.id || "",
            title: context ? context.name : scene.name,
            detail: context ? "Workspace context" : "Audio scene",
            screenName: ScreenService.resolve(screenName || "")
        }, force);
    }

    function previewScene(sceneId, screenName) {
        const scene = AudioService.scenes.find(item => item.id === sceneId);
        return scene ? offerScene({
            sceneId: scene.id,
            deviceKey: scene.outputDeviceKey || scene.inputDeviceKey
        }, screenName, true) : false;
    }

    function offerDisplay(screenName) {
        const context = ConfigService.workspaceContexts.find(item => item.placements.some(placement => placement.screenName === screenName));
        if (!context)
            return false;
        return offer({
            kind: "display",
            key: screenName,
            contextId: context.id,
            title: context.name,
            detail: "Workspace context · " + screenName,
            screenName: screenName
        });
    }

    function reconcileScreens() {
        const current = Quickshell.screens.map(screen => screen.name);
        if (knownScreens.length) {
            const added = current.filter(name => !knownScreens.includes(name));
            if (added.length)
                offerDisplay(added[0]);
        }
        knownScreens = current;
    }

    function snapshot() {
        return {
            visible: visible,
            suggestion: suggestion,
            pending: pending
        };
    }

    Component.onCompleted: reconcileScreens()

    Connections {
        target: AudioService
        function onDeviceSuggestionOccurred(rule) {
            root.offerScene(rule);
        }
    }

    Connections {
        target: Quickshell
        function onScreensChanged() {
            root.reconcileScreens();
        }
    }

    Connections {
        target: LockController
        function onLockedChanged() {
            if (LockController.locked)
                root.dismiss();
        }
    }

    Timer {
        id: settleTimer
        interval: 380
        onTriggered: {
            clearTimer.stop();
            root.suggestion = root.pending;
            root.pending = null;
            root.showing = root.suggestion !== null;
            hideTimer.restart();
        }
    }

    Timer {
        id: hideTimer
        interval: 9000
        onTriggered: root.dismiss()
    }

    Timer {
        id: clearTimer
        interval: 400
        onTriggered: root.suggestion = null
    }
}
