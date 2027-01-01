pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.config
import "SystemMetricsModel.js" as Model

Singleton {
    id: root

    property int consumers: 0
    property bool available: false
    property bool sampling: false
    property real cpuPercent: -1
    property int logicalCpuCount: 1
    property real memoryUsedKiB: 0
    property real memoryTotalKiB: 0
    property var cpuHistory: []
    property var memoryHistory: []
    property var previousSample: null

    readonly property bool observing: consumers > 0
    readonly property int sampleIntervalMs: ConfigService.performanceOverlaySampleIntervalMs
    readonly property real memoryPercent: memoryTotalKiB > 0 ? memoryUsedKiB / memoryTotalKiB * 100 : -1

    function acquire() {
        consumers += 1;
        if (consumers === 1) {
            previousSample = null;
            cpuHistory = [];
            memoryHistory = [];
            refresh();
        }
    }

    function release() {
        consumers = Math.max(0, consumers - 1);
        if (consumers === 0) {
            sampleTimer.stop();
            previousSample = null;
            cpuHistory = [];
            memoryHistory = [];
            available = false;
        }
    }

    function refresh() {
        if (observing && !sampleProcess.running) {
            sampling = true;
            sampleProcess.running = true;
        }
    }

    function accept(output) {
        if (!observing) {
            sampling = false;
            return;
        }
        const next = Model.parse(output);
        if (!next) {
            available = false;
            sampling = false;
            return;
        }
        cpuPercent = Model.cpuPercent(previousSample, next);
        logicalCpuCount = next.logicalCpuCount;
        previousSample = next;
        memoryUsedKiB = next.memoryUsedKiB;
        memoryTotalKiB = next.memoryTotalKiB;
        cpuHistory = cpuHistory.concat(cpuPercent < 0 ? 0 : cpuPercent).slice(-30);
        memoryHistory = memoryHistory.concat(memoryPercent).slice(-30);
        available = true;
        sampling = false;
    }

    Timer {
        id: sampleTimer
        interval: root.sampleIntervalMs
        repeat: true
        running: root.observing
        onTriggered: root.refresh()
    }

    Process {
        id: sampleProcess
        command: ["cat", "/proc/stat", "/proc/meminfo"]
        stdout: StdioCollector {
            onStreamFinished: root.accept(text)
        }
        onExited: exitCode => {
            root.sampling = false;
            if (exitCode !== 0)
                root.available = false;
        }
    }
}
