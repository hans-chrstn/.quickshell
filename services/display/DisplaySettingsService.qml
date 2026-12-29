pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "DisplayLayoutModel.js" as DisplayLayoutModel

Singleton {
    id: root

    property bool active: false
    property bool busy: false
    property bool awaitingConfirmation: false
    property string selectedName: ""
    property string error: ""
    property var monitors: []
    property var draft: null
    property var previous: null
    property string operation: ""
    property string watchdogUnit: ""
    property int secondsRemaining: 0
    property string identifyingName: ""

    function setActive(value) {
        active = value === true;
        if (active)
            refresh();
    }

    function refresh() {
        if (probe.running || busy || awaitingConfirmation)
            return false;
        probe.output = "";
        probe.running = true;
        return true;
    }

    function select(name) {
        if (awaitingConfirmation || busy)
            return false;
        const record = monitors.find(item => item.name === name);
        if (!record)
            return false;
        selectedName = record.name;
        draft = Object.assign({}, record);
        return true;
    }

    function updateDraft(values) {
        if (!draft || busy || awaitingConfirmation)
            return false;
        const next = Object.assign({}, draft, values || ({}));
        if (!DisplayLayoutModel.luaRule(next))
            return false;
        draft = next;
        return true;
    }

    function apply() {
        if (busy || awaitingConfirmation || !draft)
            return false;
        const current = monitors.find(item => item.name === draft.name);
        const rule = DisplayLayoutModel.luaRule(draft);
        if (!current || !rule)
            return false;
        previous = Object.assign({}, current);
        watchdogUnit = "inspire-display-rollback-" + Date.now();
        operation = "arm";
        error = "";
        busy = true;
        armProcess.output = "";
        armProcess.command = ["systemd-run", "--user", "--collect", "--on-active=25s", "--unit=" + watchdogUnit, "--setenv=HYPRLAND_INSTANCE_SIGNATURE=" + (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || ""), "--setenv=XDG_RUNTIME_DIR=" + (Quickshell.env("XDG_RUNTIME_DIR") || ""), "/run/current-system/sw/bin/hyprctl", "eval", DisplayLayoutModel.luaRule(previous)];
        armProcess.running = true;
        return true;
    }

    function confirm() {
        if (!awaitingConfirmation || busy)
            return false;
        busy = true;
        operation = "confirm";
        disarmWatchdog();
        return true;
    }

    function disarmWatchdog() {
        disarmProcess.command = ["systemctl", "--user", "stop", watchdogUnit + ".timer"];
        disarmProcess.running = true;
    }

    function revert() {
        if (!awaitingConfirmation || busy || !previous)
            return false;
        revertTimer.stop();
        countdownTimer.stop();
        secondsRemaining = 0;
        awaitingConfirmation = false;
        operation = "revert";
        busy = true;
        applyProcess.output = "";
        applyProcess.command = ["hyprctl", "eval", DisplayLayoutModel.luaRule(previous)];
        applyProcess.running = true;
        return true;
    }

    function snapshot() {
        return {
            active: active,
            busy: busy,
            awaitingConfirmation: awaitingConfirmation,
            selectedName: selectedName,
            secondsRemaining: secondsRemaining,
            monitors: monitors,
            draft: draft,
            error: error
        };
    }

    function identify(name) {
        identifyingName = String(name || "all");
        identifyTimer.restart();
    }

    Timer {
        id: identifyTimer
        interval: 2400
        onTriggered: root.identifyingName = ""
    }

    Timer {
        id: revertTimer
        interval: 15000
        onTriggered: root.revert()
    }

    Timer {
        id: countdownTimer
        interval: 1000
        repeat: true
        onTriggered: root.secondsRemaining = Math.max(0, root.secondsRemaining - 1)
    }

    Process {
        id: probe
        command: ["hyprctl", "-j", "monitors"]
        property string output: ""
        stdout: StdioCollector {
            onStreamFinished: probe.output = text
        }
        stderr: StdioCollector {}
        onExited: exitCode => {
            if (exitCode !== 0) {
                root.error = "Displays are unavailable from Hyprland.";
                return;
            }
            try {
                const rows = DisplayLayoutModel.normalize(JSON.parse(output));
                root.monitors = rows;
                if (!rows.some(item => item.name === root.selectedName))
                    root.selectedName = rows[0]?.name || "";
                if (!root.draft || root.draft.name !== root.selectedName)
                    root.draft = rows.find(item => item.name === root.selectedName) || null;
                root.error = "";
            } catch (exception) {
                root.error = "Display information could not be read.";
            }
        }
    }

    Process {
        id: armProcess
        property string output: ""
        stdout: StdioCollector {
            onStreamFinished: armProcess.output = text
        }
        stderr: StdioCollector {}
        onExited: exitCode => {
            if (exitCode !== 0) {
                root.busy = false;
                root.operation = "";
                root.previous = null;
                root.watchdogUnit = "";
                root.error = "Automatic rollback is unavailable. The display was not changed.";
                return;
            }
            root.operation = "apply";
            applyProcess.output = "";
            applyProcess.command = ["hyprctl", "eval", DisplayLayoutModel.luaRule(root.draft)];
            applyProcess.running = true;
        }
    }

    Process {
        id: disarmProcess
        stderr: StdioCollector {}
        onExited: exitCode => {
            if (root.operation !== "confirm")
                return;
            root.busy = false;
            root.operation = "";
            if (exitCode !== 0) {
                root.error = "Rollback could not be canceled. The display may revert shortly.";
                return;
            }
            revertTimer.stop();
            countdownTimer.stop();
            root.secondsRemaining = 0;
            root.awaitingConfirmation = false;
            root.previous = null;
            root.watchdogUnit = "";
            root.refresh();
        }
    }

    Process {
        id: applyProcess
        property string output: ""
        stdout: StdioCollector {
            onStreamFinished: applyProcess.output = text
        }
        stderr: StdioCollector {}
        onExited: exitCode => {
            const completed = root.operation;
            root.busy = false;
            root.operation = "";
            if (exitCode !== 0 || !output.trim().startsWith("ok")) {
                root.error = completed === "apply" ? "The display change was rejected." : "Automatic rollback failed; reload Hyprland's monitor configuration.";
                if (completed === "apply") {
                    root.disarmWatchdog();
                    root.previous = null;
                }
                return;
            }
            if (completed === "apply") {
                root.awaitingConfirmation = true;
                root.secondsRemaining = 15;
                revertTimer.restart();
                countdownTimer.restart();
            } else {
                root.draft = Object.assign({}, root.previous);
                root.previous = null;
                root.disarmWatchdog();
                root.refresh();
            }
        }
    }
}
