pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property int consumers: 0
    property var records: []
    property string query: ""
    property string error: ""
    property bool busy: false
    property string pendingType: ""
    property string pendingApp: ""
    readonly property string executable: Quickshell.env("QS_DEFAULT_APPS_PATH") || ""
    readonly property var visibleRows: {
        const term = query.trim().toLowerCase();
        const matches = term.length > 0 ? records.filter(row => (row.id + " " + row.name + " " + row.apps.map(app => app.name).join(" ")).toLowerCase().includes(term)) : records;
        return matches;
    }

    function acquire() {
        consumers += 1;
        if (consumers === 1)
            refresh();
    }

    function release() {
        consumers = Math.max(0, consumers - 1);
        if (consumers === 0) {
            query = "";
            if (listProcess.running)
                listProcess.running = false;
        }
    }

    function refresh() {
        if (executable.length === 0) {
            error = "Update the shell package to manage defaults";
            return false;
        }
        if (listProcess.running || setProcess.running)
            return false;
        busy = true;
        error = "";
        listProcess.output = "";
        listProcess.command = [executable, "list"];
        listProcess.running = true;
        return true;
    }

    function setDefault(type, appId) {
        if (busy || setProcess.running)
            return false;
        const row = records.find(record => record.id === type);
        if (!row || !row.apps.some(app => app.id === appId))
            return false;
        pendingType = type;
        pendingApp = appId;
        busy = true;
        error = "";
        setProcess.output = "";
        setProcess.command = [executable, "set", type, appId];
        setProcess.running = true;
        return true;
    }

    Timer {
        running: root.consumers > 0
        interval: 120000
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: listProcess
        property string output: ""
        stdout: StdioCollector {
            onStreamFinished: listProcess.output = text
        }
        stderr: StdioCollector {}
        onExited: exitCode => {
            root.busy = false;
            if (exitCode !== 0) {
                root.error = "Could not read application defaults";
                return;
            }
            try {
                const result = JSON.parse(output);
                if (!Array.isArray(result.types))
                    throw new Error("Invalid response");
                root.records = result.types;
                root.error = "";
            } catch (error) {
                root.error = "Could not read application defaults";
            }
        }
    }

    Process {
        id: setProcess
        property string output: ""
        stdout: StdioCollector {
            onStreamFinished: setProcess.output = text
        }
        stderr: StdioCollector {}
        onExited: exitCode => {
            root.busy = false;
            if (exitCode !== 0) {
                try {
                    root.error = JSON.parse(output).error || "Could not change default";
                } catch (error) {
                    root.error = "Could not change default";
                }
                return;
            }
            root.records = root.records.map(row => row.id === root.pendingType ? Object.assign({}, row, {
                    defaultId: root.pendingApp
                }) : row);
            root.pendingType = "";
            root.pendingApp = "";
            root.refresh();
        }
    }
}
