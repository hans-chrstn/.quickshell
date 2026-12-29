pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "ShortcutModel.js" as ShortcutModel

Singleton {
    id: root

    property bool settingsConsumer: false
    property var binds: []
    property var globals: []
    property string error: ""
    property bool loaded: false
    property double lastRefreshMs: 0
    readonly property var items: binds.concat(globals)
    readonly property int conflictCount: binds.filter(item => item.conflict).length
    readonly property bool loading: bindProbe.running || globalsProbe.running

    function setSettingsConsumer(active) {
        settingsConsumer = active;
        if (active)
            refresh();
    }

    function ensureLoaded() {
        if (!loaded || Date.now() - lastRefreshMs > 30000)
            refresh();
    }

    function refresh() {
        if (loading)
            return false;
        bindProbe.output = "";
        globalsProbe.output = "";
        error = "";
        bindProbe.running = true;
        globalsProbe.running = true;
        lastRefreshMs = Date.now();
        return true;
    }

    function snapshot() {
        return {
            loaded: loaded,
            loading: loading,
            bindCount: binds.length,
            globalCount: globals.length,
            conflictCount: conflictCount,
            error: error
        };
    }

    Process {
        id: bindProbe
        command: ["hyprctl", "-j", "binds"]
        property string output: ""
        stdout: StdioCollector {
            onStreamFinished: bindProbe.output = text
        }
        stderr: StdioCollector {}
        onExited: exitCode => {
            if (exitCode !== 0) {
                root.error = "Shortcuts are unavailable from the compositor.";
                root.binds = [];
                return;
            }
            try {
                root.binds = ShortcutModel.normalizeBinds(JSON.parse(output));
                root.loaded = true;
            } catch (exception) {
                root.error = "Shortcut data could not be read.";
                root.binds = [];
            }
        }
    }

    Process {
        id: globalsProbe
        command: ["hyprctl", "-j", "globalshortcuts"]
        property string output: ""
        stdout: StdioCollector {
            onStreamFinished: globalsProbe.output = text
        }
        stderr: StdioCollector {}
        onExited: exitCode => {
            if (exitCode !== 0) {
                root.globals = [];
                return;
            }
            try {
                root.globals = ShortcutModel.normalizeGlobals(JSON.parse(output));
            } catch (exception) {
                root.globals = [];
            }
        }
    }
}
