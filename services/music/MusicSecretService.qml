pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string toolPath: String(Quickshell.env("QS_SECRET_TOOL_PATH") || "")
    readonly property bool available: toolPath.length > 0
    property string slotId: "navidrome"
    property string operation: ""
    property string pendingSecret: ""
    property bool clearQueued: false
    property string error: ""
    property bool busy: operation.length > 0

    signal lookedUp(string secret)
    signal stored(bool success)
    signal cleared(bool success)

    function run(kind, args, secret) {
        if (!available || busy || process.running)
            return false;
        error = "";
        operation = kind;
        pendingSecret = secret || "";
        process.output = "";
        process.stdinEnabled = kind === "store";
        process.exec([toolPath].concat(args, ["application", "quickshell", "source", slotId]));
        timeout.restart();
        return true;
    }

    function lookup() {
        return run("lookup", ["lookup"], "");
    }

    function store(secret) {
        if (!secret || secret.length > 4096)
            return false;
        return run("store", ["store", "--label=Quickshell music"], secret);
    }

    function clear() {
        if (busy || process.running) {
            clearQueued = true;
            return true;
        }
        return run("clear", ["clear"], "");
    }

    function finish(success) {
        const kind = operation;
        const value = kind === "lookup" && success ? process.output.trim() : "";
        operation = "";
        pendingSecret = "";
        process.output = "";
        timeout.stop();
        if (kind === "lookup")
            lookedUp(value);
        else if (kind === "store")
            stored(success);
        else if (kind === "clear")
            cleared(success);
        if (clearQueued && kind !== "clear") {
            clearQueued = false;
            Qt.callLater(root.clear);
        }
    }

    Process {
        id: process
        property string output: ""
        stdout: StdioCollector {
            onStreamFinished: process.output = text
        }
        stderr: StdioCollector {}
        onStarted: if (root.operation === "store") {
            write(root.pendingSecret);
            stdinEnabled = false;
            root.pendingSecret = "";
        }
        onExited: exitCode => {
            if (!root.busy) {
                if (root.clearQueued) {
                    root.clearQueued = false;
                    Qt.callLater(root.clear);
                }
                return;
            }
            if (exitCode !== 0 && root.operation !== "lookup")
                root.error = "Keyring unavailable";
            root.finish(exitCode === 0);
        }
    }

    Timer {
        id: timeout
        interval: 8000
        onTriggered: {
            if (!root.busy)
                return;
            root.error = "Keyring unavailable";
            process.running = false;
            root.finish(false);
        }
    }
}
