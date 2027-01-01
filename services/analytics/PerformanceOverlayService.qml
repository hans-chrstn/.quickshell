pragma Singleton

import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.services.config
import qs.services.session
import qs.services.windows

Singleton {
    id: root

    property bool systemAcquired: false
    property bool processAcquired: false
    property bool windowAcquired: false
    property var targetCpuHistory: []
    property var targetMemoryHistory: []
    property real frameAccumulatedMs: 0
    property int frameCount: 0
    property real shellFps: -1
    property real shellFrameTimeMs: -1
    property var shellFpsHistory: []
    property var shellFrameTimeHistory: []
    property var appFpsHistory: []
    property var presentIntervalHistory: []
    property int frameCapturedPid: 0
    property string pendingLaunchToken: ""
    property var pendingWindowAddresses: []
    property var pendingPidRefreshes: []
    property bool launchMatched: false
    property string launchError: ""

    readonly property bool enabled: ConfigService.performanceOverlayEnabled
    readonly property string targetAppId: ConfigService.performanceOverlayTargetApp
    readonly property string mode: ConfigService.performanceOverlayMode === "summary" ? "summary" : "trends"
    readonly property bool positionLocked: ConfigService.performanceOverlayPositionLocked
    readonly property real positionX: ConfigService.performanceOverlayPositionX
    readonly property real positionY: ConfigService.performanceOverlayPositionY
    readonly property int widthPixels: ConfigService.performanceOverlayWidth
    readonly property int graphHeight: ConfigService.performanceOverlayGraphHeight
    readonly property int sampleIntervalMs: ConfigService.performanceOverlaySampleIntervalMs
    readonly property bool fadeWhenIdle: ConfigService.performanceOverlayFadeWhenIdle
    readonly property int idleDelayMs: ConfigService.performanceOverlayIdleDelayMs
    readonly property color textColor: /^#[0-9a-fA-F]{6}$/.test(ConfigService.performanceOverlayTextColor) ? ConfigService.performanceOverlayTextColor : Theme.textPrimary
    readonly property real textScale: ConfigService.performanceOverlayTextScale
    readonly property real backdropOpacity: ConfigService.performanceOverlayBackdropOpacity
    readonly property bool textOutline: ConfigService.performanceOverlayTextOutline
    readonly property bool textBold: ConfigService.performanceOverlayTextWeight !== "regular"
    readonly property bool showCpu: ConfigService.performanceOverlayShowCpu
    readonly property bool showMemory: ConfigService.performanceOverlayShowMemory
    readonly property bool showShellFps: ConfigService.performanceOverlayShowShellFps
    readonly property bool showFrameTime: ConfigService.performanceOverlayShowFrameTime
    readonly property bool showAppFps: ConfigService.performanceOverlayShowAppFps
    readonly property bool showPresentInterval: ConfigService.performanceOverlayShowPresentInterval
    readonly property bool showSystemReference: ConfigService.performanceOverlayShowSystemReference
    readonly property string targetStartupClass: String(DesktopEntries.byId(targetAppId)?.startupClass || "")
    readonly property var targetWindow: targetAppId ? WindowService.windows.find(window => window.pid > 0 && (window.appId.toLowerCase() === targetAppId.toLowerCase() || (targetStartupClass && window.appId.toLowerCase() === targetStartupClass.toLowerCase()) || "pid:" + window.pid === targetAppId)) || null : null
    readonly property var targetName: String(DesktopEntries.byId(targetAppId)?.name || DesktopEntries.heuristicLookup(targetAppId)?.name || targetWindow?.title || targetAppId || "")
    readonly property var targetPid: resolveTargetPid()
    readonly property var targetProcess: targetPid > 0 ? ProcessAnalyticsService.records.find(record => record.pid === targetPid) || null : null
    readonly property bool appFramesAvailable: Boolean(frameLoader.item?.available)
    property bool frameCaptureActive: false
    readonly property real appFps: Number(frameLoader.item?.fps || 0)
    readonly property real presentIntervalMs: Number(frameLoader.item?.presentIntervalMs || 0)
    readonly property real longestPresentIntervalMs: Number(frameLoader.item?.longestPresentIntervalMs || 0)
    readonly property string frameMetricsError: String(frameLoader.item?.error || (Quickshell.env("QS_FRAME_METRICS_AVAILABLE") === "1" ? "" : "Frame metrics plugin unavailable"))
    readonly property string screenName: ScreenService.resolve(ConfigService.performanceOverlayScreen)
    readonly property var primaryCpuHistory: targetAppId ? targetCpuHistory : SystemMetricsService.cpuHistory
    readonly property var primaryMemoryHistory: targetAppId ? targetMemoryHistory : SystemMetricsService.memoryHistory
    readonly property var metricIds: {
        const ids = [];
        if (showCpu)
            ids.push("cpu");
        if (showMemory)
            ids.push("memory");
        if (showShellFps)
            ids.push("shell-fps");
        if (showFrameTime)
            ids.push("frame-time");
        if (frameCaptureActive && showAppFps)
            ids.push("app-fps");
        if (frameCaptureActive && showPresentInterval)
            ids.push("present-interval");
        return ids;
    }

    function metricLabel(id) {
        return ({
                cpu: "CPU",
                memory: "Memory",
                "shell-fps": "Shell FPS",
                "frame-time": "Shell frame time",
                "app-fps": "App FPS",
                "present-interval": "Frame spacing"
            })[id] || "";
    }

    function metricValue(id) {
        if (id === "cpu") {
            const value = Number(targetAppId ? targetProcess?.cpuPercent / SystemMetricsService.logicalCpuCount : SystemMetricsService.cpuPercent);
            return Number.isFinite(value) && value >= 0 ? value.toFixed(1) + "%" : "—";
        }
        if (id === "memory") {
            const value = Number(targetAppId ? targetProcess?.rssKiB : SystemMetricsService.memoryUsedKiB);
            return Number.isFinite(value) && value > 0 ? formatMemory(value) : "—";
        }
        if (id === "shell-fps")
            return shellFps >= 0 ? shellFps.toFixed(0) : "—";
        if (id === "frame-time")
            return shellFrameTimeMs >= 0 ? shellFrameTimeMs.toFixed(1) + " ms" : "—";
        if (id === "app-fps")
            return appFramesAvailable ? appFps.toFixed(0) : "—";
        if (id === "present-interval")
            return appFramesAvailable ? presentIntervalMs.toFixed(1) + " ms" : "—";
        return "—";
    }

    function metricSamples(id) {
        if (id === "cpu")
            return primaryCpuHistory;
        if (id === "memory")
            return primaryMemoryHistory;
        if (id === "shell-fps")
            return shellFpsHistory;
        if (id === "frame-time")
            return shellFrameTimeHistory;
        if (id === "app-fps")
            return appFpsHistory;
        if (id === "present-interval")
            return presentIntervalHistory;
        return [];
    }

    function formatMemory(kib) {
        const value = Number(kib) || 0;
        return value >= 1048576 ? (value / 1048576).toFixed(1) + " GiB" : (value / 1024).toFixed(0) + " MiB";
    }

    function resolveTargetPid() {
        const pid = Number(targetWindow?.pid || 0);
        return Number.isSafeInteger(pid) && pid > 0 ? pid : 0;
    }

    function syncConsumers() {
        const active = enabled && !LockController.locked;
        if (active !== systemAcquired) {
            if (active)
                SystemMetricsService.acquire();
            else
                SystemMetricsService.release();
            systemAcquired = active;
        }
        const needsWindow = active && (targetAppId.length > 0 || pendingLaunchToken.length > 0);
        if (needsWindow !== windowAcquired) {
            WindowService.setPerformanceConsumer(needsWindow);
            windowAcquired = needsWindow;
        }
        const needsProcess = active && targetPid > 0;
        if (needsProcess !== processAcquired) {
            ProcessAnalyticsService.setOverlayConsumer(needsProcess);
            processAcquired = needsProcess;
        }
    }

    function syncFrameLoader() {
        frameLoader.active = Boolean(Quickshell.env("QS_FRAME_METRICS_AVAILABLE") === "1" && enabled && !LockController.locked && (targetPid > 0 || pendingLaunchToken.length > 0));
    }

    function setEnabled(value) {
        return ConfigService.setSetting("performanceOverlayEnabled", Boolean(value));
    }

    function setScreen(name) {
        const requested = String(name || "");
        if (!Quickshell.screens.some(screen => screen.name === requested))
            return false;
        return ConfigService.setSetting("performanceOverlayScreen", requested);
    }

    function setMode(value) {
        return (value === "summary" || value === "trends") && ConfigService.setSetting("performanceOverlayMode", value);
    }

    function setTargetApp(value, keepLaunchTracking) {
        const requested = String(value || "").trim();
        if (requested && !WindowService.windows.some(window => window.appId.toLowerCase() === requested.toLowerCase() || "pid:" + window.pid === requested))
            return false;
        if (!keepLaunchTracking) {
            pendingLaunchToken = "";
            pendingWindowAddresses = [];
            pendingPidRefreshes = [];
            launchMatched = false;
            launchTimeout.stop();
        }
        launchError = "";
        targetCpuHistory = [];
        targetMemoryHistory = [];
        appFpsHistory = [];
        presentIntervalHistory = [];
        return ConfigService.setSetting("performanceOverlayTargetApp", requested);
    }

    function launchToken() {
        let token = "";
        for (let index = 0; index < 4; ++index)
            token += Math.floor(Math.random() * 0x100000000).toString(16).padStart(8, "0");
        return token;
    }

    function startMonitoredArguments(argv, workingDirectory) {
        if (LockController.locked)
            return "Unlock before launching an app";
        if (!FrameMetricsLaunchService.available)
            return "Frame monitoring is unavailable";
        if (!Array.isArray(argv) || argv.length === 0 || argv.some(part => typeof part !== "string" || !part.length))
            return "No launch command is available";
        if (!enabled && !setEnabled(true))
            return "Could not show the overlay";
        const token = launchToken();
        const baseline = WindowService.windows.map(window => window.address);
        const error = FrameMetricsLaunchService.launch(argv, token, workingDirectory);
        if (error)
            return error;
        pendingWindowAddresses = baseline;
        pendingPidRefreshes = [];
        launchMatched = false;
        pendingLaunchToken = token;
        launchError = "";
        launchTimeout.restart();
        WindowService.refresh();
        syncConsumers();
        syncFrameLoader();
        return "";
    }

    function startMonitoredCommand(text) {
        const parsed = FrameMetricsLaunchService.command(text);
        return parsed.error || startMonitoredArguments(parsed.argv, "");
    }

    function startMonitoredApplication(entry) {
        if (!entry)
            return "Application unavailable";
        return startMonitoredArguments(Array.from(entry.command || []), entry.workingDirectory || "");
    }

    function matchPendingWindow() {
        if (!pendingLaunchToken || !frameLoader.item)
            return;
        for (const window of WindowService.windows) {
            if (pendingWindowAddresses.includes(window.address))
                continue;
            if (window.pid <= 0) {
                if (!pendingPidRefreshes.includes(window.address)) {
                    pendingPidRefreshes = pendingPidRefreshes.concat(window.address);
                    Qt.callLater(WindowService.refresh);
                }
                continue;
            }
            if (!frameLoader.item.matchesLaunch(window.pid, pendingLaunchToken))
                continue;
            const target = window.appId && WindowService.windows.filter(candidate => candidate.appId.toLowerCase() === window.appId.toLowerCase()).length === 1 ? window.appId : "pid:" + window.pid;
            pendingWindowAddresses = pendingWindowAddresses.concat(window.address);
            launchMatched = true;
            setTargetApp(target, true);
            return;
        }
    }

    function setPosition(x, y) {
        if (positionLocked || !Number.isFinite(Number(x)) || !Number.isFinite(Number(y)))
            return false;
        return ConfigService.setSetting("performanceOverlayPositionX", Math.max(0, Math.min(1, Number(x)))) && ConfigService.setSetting("performanceOverlayPositionY", Math.max(0, Math.min(1, Number(y))));
    }

    function setPositionLocked(value) {
        return ConfigService.setSetting("performanceOverlayPositionLocked", Boolean(value));
    }

    function setWidth(value) {
        return ConfigService.setSetting("performanceOverlayWidth", value);
    }

    function setGraphHeight(value) {
        return ConfigService.setSetting("performanceOverlayGraphHeight", value);
    }

    function setSampleInterval(value) {
        return ConfigService.setSetting("performanceOverlaySampleIntervalMs", value);
    }

    function setFadeWhenIdle(value) {
        return ConfigService.setSetting("performanceOverlayFadeWhenIdle", Boolean(value));
    }

    function setIdleDelay(value) {
        return ConfigService.setSetting("performanceOverlayIdleDelayMs", value);
    }

    function setTextColor(value) {
        const color = String(value || "");
        return (!color || /^#[0-9a-fA-F]{6}$/.test(color)) && ConfigService.setSetting("performanceOverlayTextColor", color);
    }

    function updateFrameCaptureActive() {
        frameCaptureActive = (frameCapturedPid > 0 && frameCapturedPid === targetPid) || (launchMatched && targetPid > 0 && pendingLaunchToken.length > 0);
    }

    function setTextScale(value) {
        return ConfigService.setSetting("performanceOverlayTextScale", value);
    }

    function setBackdropOpacity(value) {
        return ConfigService.setSetting("performanceOverlayBackdropOpacity", value);
    }

    function setTextOutline(value) {
        return ConfigService.setSetting("performanceOverlayTextOutline", value);
    }

    function setTextWeight(value) {
        return (value === "regular" || value === "bold") && ConfigService.setSetting("performanceOverlayTextWeight", value);
    }

    function setMetricVisible(id, visible) {
        const names = ({
                cpu: "performanceOverlayShowCpu",
                memory: "performanceOverlayShowMemory",
                "shell-fps": "performanceOverlayShowShellFps",
                "frame-time": "performanceOverlayShowFrameTime",
                "app-fps": "performanceOverlayShowAppFps",
                "present-interval": "performanceOverlayShowPresentInterval"
            });
        const key = names[id];
        if (!key)
            return false;
        if (!visible && ((id === "cpu" && !showMemory) || (id === "memory" && !showCpu)))
            return false;
        if (!visible && metricIds.length <= 1 && ConfigService[key])
            return false;
        return ConfigService.setSetting(key, Boolean(visible));
    }

    function setSystemReferenceVisible(visible) {
        return ConfigService.setSetting("performanceOverlayShowSystemReference", Boolean(visible));
    }

    function recordFrameTime(seconds) {
        const duration = Number(seconds) * 1000;
        if (!systemAcquired || (!showShellFps && !showFrameTime) || !Number.isFinite(duration) || duration <= 0 || duration > 500)
            return;
        frameAccumulatedMs += duration;
        frameCount += 1;
    }

    function publishFrameMetrics() {
        if (frameCount === 0)
            return;
        shellFrameTimeMs = frameAccumulatedMs / frameCount;
        shellFps = 1000 / shellFrameTimeMs;
        shellFpsHistory = shellFpsHistory.concat(shellFps).slice(-30);
        shellFrameTimeHistory = shellFrameTimeHistory.concat(shellFrameTimeMs).slice(-30);
        frameAccumulatedMs = 0;
        frameCount = 0;
    }

    function snapshot() {
        return {
            enabled: enabled,
            screenName: screenName,
            mode: mode,
            targetAppId: targetAppId,
            targetPid: targetPid,
            pendingLaunch: pendingLaunchToken.length > 0 && !launchMatched,
            launchTracking: pendingLaunchToken.length > 0,
            launchError: launchError,
            frameSourceLoaded: Boolean(frameLoader.item),
            observedWindowCount: WindowService.windows.length,
            positionX: positionX,
            positionY: positionY,
            positionLocked: positionLocked,
            widthPixels: widthPixels,
            graphHeight: graphHeight,
            sampleIntervalMs: sampleIntervalMs,
            fadeWhenIdle: fadeWhenIdle,
            idleDelayMs: idleDelayMs,
            textColor: ConfigService.performanceOverlayTextColor,
            textScale: textScale,
            backdropOpacity: backdropOpacity,
            textOutline: textOutline,
            textWeight: ConfigService.performanceOverlayTextWeight,
            metrics: metricIds,
            frameCaptureActive: frameCaptureActive,
            shellFps: shellFps,
            shellFrameTimeMs: shellFrameTimeMs,
            appFramesAvailable: appFramesAvailable,
            appFps: appFramesAvailable ? appFps : null,
            presentIntervalMs: appFramesAvailable ? presentIntervalMs : null,
            longestPresentIntervalMs: appFramesAvailable ? longestPresentIntervalMs : null,
            frameMetricsError: frameMetricsError,
            systemObserving: SystemMetricsService.observing,
            processObserving: ProcessAnalyticsService.observing
        };
    }

    onFrameCapturedPidChanged: updateFrameCaptureActive()
    onLaunchMatchedChanged: updateFrameCaptureActive()

    onEnabledChanged: {
        syncConsumers();
        syncFrameLoader();
    }
    onTargetAppIdChanged: {
        frameCapturedPid = 0;
        updateFrameCaptureActive();
        syncConsumers();
    }
    onPendingLaunchTokenChanged: {
        updateFrameCaptureActive();
        syncConsumers();
        syncFrameLoader();
    }
    onTargetPidChanged: {
        frameCapturedPid = 0;
        updateFrameCaptureActive();
        targetCpuHistory = [];
        targetMemoryHistory = [];
        appFpsHistory = [];
        presentIntervalHistory = [];
        if (frameLoader.item) {
            frameLoader.item.targetPid = Math.max(0, Number(targetPid) || 0);
            frameLoader.item.observing = targetPid > 0;
        }
        syncConsumers();
        syncFrameLoader();
    }

    Loader {
        id: frameLoader
        active: false
        source: Qt.resolvedUrl("FrameMetricsSource.qml")
        onLoaded: {
            item.targetPid = Math.max(0, Number(root.targetPid) || 0);
            item.observing = root.targetPid > 0;
            Qt.callLater(root.matchPendingWindow);
        }
        onActiveChanged: if (!active) {
            root.appFpsHistory = [];
            root.presentIntervalHistory = [];
        }
    }

    Connections {
        target: frameLoader.item
        function onMetricsChanged() {
            const source = frameLoader.item;
            if (!source?.available) {
                root.appFpsHistory = [];
                root.presentIntervalHistory = [];
                return;
            }
            root.frameCapturedPid = root.targetPid;
            root.appFpsHistory = root.appFpsHistory.concat(source.fps).slice(-30);
            root.presentIntervalHistory = root.presentIntervalHistory.concat(source.presentIntervalMs).slice(-30);
        }
    }

    Connections {
        target: LockController
        function onLockedChanged() {
            root.syncConsumers();
            root.syncFrameLoader();
        }
    }

    Connections {
        target: WindowService
        function onWindowsChanged() {
            root.matchPendingWindow();
        }
    }

    Timer {
        id: launchTimeout
        interval: 600000
        repeat: false
        onTriggered: {
            root.pendingLaunchToken = "";
            root.pendingWindowAddresses = [];
            root.pendingPidRefreshes = [];
            if (!root.launchMatched)
                root.launchError = "No app window appeared. Select it from Target if it opened.";
        }
    }

    Connections {
        target: ProcessAnalyticsService
        function onRecordsChanged() {
            if (!root.enabled || !root.targetAppId)
                return;
            const process = root.targetProcess;
            if (!process)
                return;
            root.targetCpuHistory = root.targetCpuHistory.concat(process.cpuPercent / SystemMetricsService.logicalCpuCount).slice(-30);
            root.targetMemoryHistory = root.targetMemoryHistory.concat(process.rssKiB / 1024).slice(-30);
        }
    }

    Timer {
        interval: root.sampleIntervalMs
        repeat: true
        running: root.systemAcquired && (root.showShellFps || root.showFrameTime)
        onTriggered: root.publishFrameMetrics()
    }

    Component.onCompleted: {
        if (!showCpu && !showMemory)
            ConfigService.setSetting("performanceOverlayShowCpu", true);
        updateFrameCaptureActive();
        syncConsumers();
        syncFrameLoader();
    }
    Component.onDestruction: {
        if (systemAcquired)
            SystemMetricsService.release();
        if (processAcquired) {
            ProcessAnalyticsService.setOverlayConsumer(false);
        }
        if (windowAcquired) {
            WindowService.setPerformanceConsumer(false);
        }
    }
}
