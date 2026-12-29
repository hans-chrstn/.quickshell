pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.config
import qs.services.windows
import "WindowRulesModel.js" as RulesModel

Singleton {
    id: root

    property string draftAppId: ""
    property var draft: null
    property string error: ""
    property string status: ""
    property int lastExitCode: 0
    property var pendingRules: null
    property bool commitPending: false
    property string pendingOutcome: ""
    readonly property var rules: ConfigService.windowRules
    readonly property var screenNames: Quickshell.screens.map(screen => screen.name)
    readonly property var matches: RulesModel.matchingWindows(draft, WindowService.windows)
    readonly property bool applying: applyProcess.running

    function edit(appId) {
        const name = String(appId || "").trim();
        if (!/^[A-Za-z0-9._-]{1,120}$/.test(name))
            return false;
        draftAppId = name;
        draft = Object.assign({
            appId: name,
            workspaceId: 0,
            screenName: "",
            floating: false,
            width: 0,
            height: 0,
            noInitialFocus: false
        }, rules.find(rule => rule.appId === name) || ({}));
        error = "";
        status = "";
        lastExitCode = 0;
        WindowService.refresh();
        return true;
    }

    function change(field, value) {
        if (!draft || !["workspaceId", "screenName", "floating", "width", "height", "noInitialFocus"].includes(field))
            return false;
        draft = Object.assign({}, draft, {
            [field]: value
        });
        error = "";
        return true;
    }

    function applyDraft() {
        if (!ConfigService.loaded) {
            error = "Settings are still loading.";
            return false;
        }
        const normalized = RulesModel.normalizedRule(draft);
        if (!normalized) {
            error = "Choose at least one valid behavior.";
            return false;
        }
        if (normalized.screenName && !screenNames.includes(normalized.screenName)) {
            error = "That display is not connected.";
            return false;
        }
        if (draft?.floating && (Number(draft.width) > 0 || Number(draft.height) > 0) && !normalized.width) {
            error = "Enter a width from 200–4000 and height from 120–3000.";
            return false;
        }
        const updated = rules.filter(rule => rule.appId !== normalized.appId).concat([normalized]);
        if (updated.length > 12) {
            error = "Twelve rules are available.";
            return false;
        }
        return apply(updated, true);
    }

    function remove(appId) {
        if (!rules.some(rule => rule.appId === appId))
            return false;
        return apply(rules.filter(rule => rule.appId !== appId), true, "removed");
    }

    function apply(values, persist, outcome) {
        if (applying)
            return false;
        const normalized = RulesModel.normalizedRules(values);
        if (normalized.some(rule => rule.screenName && !screenNames.includes(rule.screenName))) {
            error = "A saved display is not connected.";
            return false;
        }
        pendingRules = normalized;
        commitPending = persist;
        pendingOutcome = outcome || "applied";
        error = "";
        status = "";
        applyProcess.command = ["hyprctl", "eval", RulesModel.luaProgram(normalized, Date.now())];
        applyProcess.running = true;
        return true;
    }

    function snapshot() {
        return {
            rules: rules,
            draft: draft,
            matches: matches.map(window => ({
                        title: window.title,
                        screenName: window.screenName,
                        workspaceId: window.workspaceId
                    })),
            applying: applying,
            status: status,
            error: error,
            lastExitCode: lastExitCode
        };
    }

    Connections {
        target: ConfigService
        function onLoadedChanged() {
            if (ConfigService.loaded && root.rules.length)
                root.apply(root.rules, false);
        }
    }

    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (ConfigService.loaded && root.rules.length && !root.applying)
                root.apply(root.rules, false);
        }
    }

    Component.onCompleted: if (ConfigService.loaded && rules.length)
        apply(rules, false)

    Process {
        id: applyProcess
        property string output: ""
        stdout: StdioCollector {
            onStreamFinished: applyProcess.output = text
        }
        stderr: StdioCollector {
            onStreamFinished: applyProcess.output = text
        }
        onExited: exitCode => {
            root.lastExitCode = exitCode;
            if (exitCode === 0) {
                if (root.commitPending)
                    ConfigService.setWindowRules(root.pendingRules);
                root.status = root.commitPending ? root.pendingOutcome === "removed" ? "Rule removed." : "Applied. New windows follow this rule." : "Rules restored.";
            } else {
                root.error = "Rule was not applied. Previous rules remain active.";
            }
            root.pendingRules = null;
            root.commitPending = false;
            root.pendingOutcome = "";
        }
    }
}
