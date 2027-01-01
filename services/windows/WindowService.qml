pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services.config
import qs.services.session
import "WindowFocusEffectModel.js" as FocusEffectModel
import "WindowModel.js" as WindowModel

Singleton {
    id: root

    property bool launcherConsumer: false
    property bool privacyConsumer: false
    property bool automationConsumer: false
    property bool performanceConsumer: false
    property bool frameCaptureConsumer: false
    property int revision: 0
    property var cue: null
    property string pendingAddress: ""
    readonly property var focusEffect: FocusEffectModel.resolved(ConfigService.windowFocusCuePresetId, ConfigService.windowFocusCueCustomPresets, ConfigService.windowFocusCueColor)
    readonly property var windows: WindowModel.normalize(Hyprland.toplevels.values, revision)

    function setLauncherConsumer(active) {
        launcherConsumer = active;
        if (active)
            refresh();
        else if (!privacyConsumer && !automationConsumer && !performanceConsumer && !frameCaptureConsumer)
            refreshTimer.stop();
    }

    function setPrivacyConsumer(active) {
        privacyConsumer = active;
        if (active)
            refresh();
        else if (!launcherConsumer && !automationConsumer && !performanceConsumer && !frameCaptureConsumer)
            refreshTimer.stop();
    }

    function setAutomationConsumer(active) {
        automationConsumer = active;
        if (active)
            refresh();
        else if (!launcherConsumer && !privacyConsumer && !performanceConsumer && !frameCaptureConsumer)
            refreshTimer.stop();
    }

    function setPerformanceConsumer(active) {
        performanceConsumer = active;
        if (active)
            refresh();
        else if (!launcherConsumer && !privacyConsumer && !automationConsumer && !frameCaptureConsumer)
            refreshTimer.stop();
    }

    function setFrameCaptureConsumer(active) {
        frameCaptureConsumer = active;
        if (active)
            refresh();
        else if (!launcherConsumer && !privacyConsumer && !automationConsumer && !performanceConsumer)
            refreshTimer.stop();
    }

    function refresh() {
        if (typeof Hyprland.refreshToplevels === "function")
            Hyprland.refreshToplevels();
        refreshTimer.restart();
    }

    function resolve(address) {
        return windows.find(window => window.address === address) || null;
    }

    function snapshot() {
        return {
            windowCount: windows.length,
            activeAddress: WindowModel.canonicalAddress(Hyprland.activeToplevel?.address),
            pendingAddress: pendingAddress,
            focusEffect: ConfigService.windowFocusCuePresetId,
            focusScope: ConfigService.windowFocusCueScope,
            cue: cue ? {
                address: cue.address,
                screenName: cue.screenName,
                workspaceId: cue.workspaceId,
                geometry: cue.geometry
            } : null
        };
    }

    function focus(address) {
        const target = resolve(address);
        if (!target || LockController.locked)
            return false;
        pendingAddress = address;
        cue = null;
        confirmationTimer.restart();
        settleTimer.restart();
        const native = Hyprland.toplevels.values.find(toplevel => WindowModel.canonicalAddress(toplevel.address) === address)?.wayland;
        if (native && typeof native.activate === "function") {
            native.activate();
            fallbackTimer.restart();
        } else {
            dispatchFocus();
        }
        return true;
    }

    function dispatchFocus() {
        if (!pendingAddress)
            return;
        const command = WindowModel.focusCommand(pendingAddress, Hyprland.usingLua);
        if (command)
            Hyprland.dispatch(command);
    }

    function confirm() {
        if (!pendingAddress || WindowModel.canonicalAddress(Hyprland.activeToplevel?.address) !== pendingAddress)
            return;
        Hyprland.refreshToplevels();
        const target = resolve(pendingAddress);
        pendingAddress = "";
        confirmationTimer.stop();
        fallbackTimer.stop();
        if (!target || !target.geometry || !target.screenName || !focusEffect)
            return;
        cue = target;
        cueTimer.restart();
    }

    function clearCue() {
        cueTimer.stop();
        cue = null;
    }

    onRevisionChanged: {
        if (cue && !resolve(cue.address))
            clearCue();
    }

    onFocusEffectChanged: {
        if (!focusEffect)
            clearCue();
    }

    Connections {
        target: Hyprland
        function onRawEvent() {
            if (root.launcherConsumer || root.privacyConsumer || root.automationConsumer || root.performanceConsumer || root.frameCaptureConsumer || root.pendingAddress || root.cue)
                refreshTimer.restart();
        }
        function onActiveToplevelChanged() {
            if (root.pendingAddress)
                settleTimer.restart();
            if (root.cue && WindowModel.canonicalAddress(Hyprland.activeToplevel?.address) !== root.cue.address)
                root.clearCue();
        }
        function onFocusedWorkspaceChanged() {
            if (root.cue)
                root.clearCue();
            if (root.pendingAddress)
                settleTimer.restart();
        }
    }

    Timer {
        id: refreshTimer
        interval: 60
        onTriggered: ++root.revision
    }

    Timer {
        id: settleTimer
        interval: 140
        onTriggered: root.confirm()
    }

    Timer {
        id: fallbackTimer
        interval: 260
        onTriggered: root.dispatchFocus()
    }

    Timer {
        id: confirmationTimer
        interval: 900
        onTriggered: {
            root.pendingAddress = "";
            fallbackTimer.stop();
        }
    }

    Timer {
        id: cueTimer
        interval: Design.reducedMotion ? Design.windowFocusCueDuration : (root.focusEffect?.duration || Design.windowFocusCueDuration)
        onTriggered: root.clearCue()
    }
}
