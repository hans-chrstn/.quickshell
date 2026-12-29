pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.config
import "ProcessAnalyticsModel.js" as Model

Singleton {
    id: root

    property int consumers: 0
    property var records: []
    property int selectedPid: Quickshell.processId
    property string sortMode: "cpu"
    property string query: ""
    property bool available: false
    property bool sampling: false
    property string error: ""
    property double sampledAtMs: 0
    property var cpuHistory: []
    property var memoryHistory: []
    property bool overlayConsumer: false

    readonly property bool observing: consumers > 0
    readonly property int sampleIntervalMs: overlayConsumer ? ConfigService.performanceOverlaySampleIntervalMs : 3000
    readonly property var visibleRows: Model.visible(records, sortMode, query)
    readonly property var selectedProcess: records.find(record => record.pid === selectedPid) || null

    function acquire() {
        consumers += 1;
        if (consumers === 1) {
            sampledAtMs = 0;
            records = [];
            cpuHistory = [];
            memoryHistory = [];
            refresh();
        }
    }

    function setOverlayConsumer(active) {
        if (overlayConsumer === active)
            return;
        overlayConsumer = active;
        if (active)
            acquire();
        else
            release();
    }

    function release() {
        consumers = Math.max(0, consumers - 1);
        if (consumers === 0) {
            sampleTimer.stop();
            records = [];
            cpuHistory = [];
            memoryHistory = [];
            available = false;
            sampledAtMs = 0;
        }
    }

    function refresh() {
        if (!observing || sampleProcess.running)
            return;
        sampling = true;
        sampleProcess.running = true;
    }

    function accept(output) {
        if (!observing) {
            sampling = false;
            return;
        }
        const now = Date.now();
        const next = Model.withCpuRates(Model.parse(output), records, now - sampledAtMs);
        if (next.length === 0) {
            available = false;
            error = "Process information is unavailable";
            sampling = false;
            return;
        }
        records = next;
        sampledAtMs = now;
        available = true;
        error = "";
        sampling = false;
        const selected = next.find(record => record.pid === selectedPid);
        if (selected) {
            cpuHistory = cpuHistory.concat(selected.cpuPercent).slice(-24);
            memoryHistory = memoryHistory.concat(selected.rssKiB / 1024).slice(-24);
        }
    }

    function selectProcess(pid) {
        const nextPid = Number(pid);
        if (!Number.isSafeInteger(nextPid) || !records.some(record => record.pid === nextPid))
            return false;
        if (selectedPid !== nextPid) {
            selectedPid = nextPid;
            cpuHistory = [];
            memoryHistory = [];
            const selected = records.find(record => record.pid === nextPid);
            cpuHistory = [selected.cpuPercent];
            memoryHistory = [selected.rssKiB / 1024];
        }
        return true;
    }

    function setSortMode(mode) {
        if (mode !== "cpu" && mode !== "memory")
            return false;
        sortMode = mode;
        return true;
    }

    function snapshot() {
        return {
            observing: observing,
            consumers: consumers,
            available: available,
            sampling: sampling,
            sampledAtMs: sampledAtMs,
            sampleIntervalMs: sampleIntervalMs,
            totalProcesses: records.length,
            selectedPid: selectedPid,
            selectedProcess: selectedProcess,
            sortMode: sortMode,
            query: query,
            rows: visibleRows,
            error: error
        };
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
        command: ["ps", "-eo", "pid=,ppid=,rss=,stat=,etime=,time=,comm="]
        stdout: StdioCollector {
            onStreamFinished: root.accept(text)
        }
        onExited: exitCode => {
            root.sampling = false;
            if (exitCode !== 0) {
                root.available = false;
                root.error = "Process information is unavailable";
            }
        }
    }
}
