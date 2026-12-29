pragma Singleton

import QtQuick
import Quickshell
import qs.services
import qs.services.config
import qs.services.session
import qs.services.windows

Singleton {
    id: root

    property bool systemAcquired: false
    property bool processAcquired: false
    property var targetCpuHistory: []
    property var targetMemoryHistory: []
    property real frameAccumulatedMs: 0
    property int frameCount: 0
    property real shellFps: -1
    property real shellFrameTimeMs: -1
    property var shellFpsHistory: []
    property var shellFrameTimeHistory: []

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
    readonly property bool showCpu: ConfigService.performanceOverlayShowCpu
    readonly property bool showMemory: ConfigService.performanceOverlayShowMemory
    readonly property bool showShellFps: ConfigService.performanceOverlayShowShellFps
    readonly property bool showFrameTime: ConfigService.performanceOverlayShowFrameTime
    readonly property bool showSystemReference: ConfigService.performanceOverlayShowSystemReference
    readonly property var targetWindow: WindowService.windows.find(window => window.appId.toLowerCase() === targetAppId.toLowerCase() && window.pid > 0) || null
    readonly property var targetProcess: ProcessAnalyticsService.records.find(record => record.pid === targetWindow?.pid) || null
    readonly property string screenName: ScreenService.resolve(ConfigService.performanceOverlayScreen)
    readonly property var primaryCpuHistory: targetAppId ? targetCpuHistory : SystemMetricsService.cpuHistory
    readonly property var primaryMemoryHistory: targetAppId ? targetMemoryHistory : SystemMetricsService.memoryHistory
    readonly property var metricRows: {
        const rows = [];
        const cpuCandidate = Number(targetAppId ? targetProcess?.cpuPercent : SystemMetricsService.cpuPercent);
        const memoryCandidate = Number(targetAppId ? targetProcess?.rssKiB : SystemMetricsService.memoryUsedKiB);
        const cpu = Number.isFinite(cpuCandidate) ? cpuCandidate : -1;
        const memory = Number.isFinite(memoryCandidate) ? memoryCandidate : 0;
        if (showCpu)
            rows.push({
                id: "cpu",
                label: "CPU",
                value: cpu >= 0 ? cpu.toFixed(1) + "%" : "—",
                samples: primaryCpuHistory
            });
        if (showMemory)
            rows.push({
                id: "memory",
                label: "Memory",
                value: memory > 0 ? formatMemory(memory) : "—",
                samples: primaryMemoryHistory
            });
        if (showShellFps)
            rows.push({
                id: "shell-fps",
                label: "Shell FPS",
                value: shellFps >= 0 ? shellFps.toFixed(0) : "—",
                samples: shellFpsHistory
            });
        if (showFrameTime)
            rows.push({
                id: "frame-time",
                label: "Shell frame time",
                value: shellFrameTimeMs >= 0 ? shellFrameTimeMs.toFixed(1) + " ms" : "—",
                samples: shellFrameTimeHistory
            });
        return rows;
    }

    function formatMemory(kib) {
        const value = Number(kib) || 0;
        return value >= 1048576 ? (value / 1048576).toFixed(1) + " GiB" : (value / 1024).toFixed(0) + " MiB";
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
        const needsProcess = active && targetAppId.length > 0;
        if (needsProcess !== processAcquired) {
            ProcessAnalyticsService.setOverlayConsumer(needsProcess);
            WindowService.setPerformanceConsumer(needsProcess);
            processAcquired = needsProcess;
        }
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

    function setTargetApp(value) {
        const requested = String(value || "").trim();
        if (requested && !WindowService.windows.some(window => window.appId.toLowerCase() === requested.toLowerCase()))
            return false;
        targetCpuHistory = [];
        targetMemoryHistory = [];
        return ConfigService.setSetting("performanceOverlayTargetApp", requested);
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

    function setMetricVisible(id, visible) {
        const names = ({
                cpu: "performanceOverlayShowCpu",
                memory: "performanceOverlayShowMemory",
                "shell-fps": "performanceOverlayShowShellFps",
                "frame-time": "performanceOverlayShowFrameTime"
            });
        const key = names[id];
        if (!key)
            return false;
        if (!visible && metricRows.length <= 1 && ConfigService[key])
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
            targetPid: targetWindow?.pid || 0,
            positionX: positionX,
            positionY: positionY,
            positionLocked: positionLocked,
            widthPixels: widthPixels,
            graphHeight: graphHeight,
            sampleIntervalMs: sampleIntervalMs,
            fadeWhenIdle: fadeWhenIdle,
            idleDelayMs: idleDelayMs,
            metrics: metricRows.map(row => row.id),
            shellFps: shellFps,
            shellFrameTimeMs: shellFrameTimeMs,
            systemObserving: SystemMetricsService.observing,
            processObserving: ProcessAnalyticsService.observing
        };
    }

    onEnabledChanged: syncConsumers()
    onTargetAppIdChanged: syncConsumers()

    Connections {
        target: LockController
        function onLockedChanged() {
            root.syncConsumers();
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
            root.targetCpuHistory = root.targetCpuHistory.concat(process.cpuPercent).slice(-30);
            root.targetMemoryHistory = root.targetMemoryHistory.concat(process.rssKiB / 1024).slice(-30);
        }
    }

    Timer {
        interval: root.sampleIntervalMs
        repeat: true
        running: root.systemAcquired && (root.showShellFps || root.showFrameTime)
        onTriggered: root.publishFrameMetrics()
    }

    Component.onCompleted: syncConsumers()
    Component.onDestruction: {
        if (systemAcquired)
            SystemMetricsService.release();
        if (processAcquired) {
            ProcessAnalyticsService.setOverlayConsumer(false);
            WindowService.setPerformanceConsumer(false);
        }
    }
}
