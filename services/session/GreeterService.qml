pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import "GreeterSessions.js" as GreeterSessions

Singleton {
    id: root

    property var authBackend: Greetd
    property string activeScreenName: Quickshell.env("QS_GREETER_PREVIEW_SCREEN") || Quickshell.screens[0]?.name || ""
    property string username: ""
    property string selectedSessionId: sessions[0]?.id || "custom"
    property var sessions: authBackend.available ? [] : [
        {
            id: "hyprland",
            name: "Hyprland",
            command: ["start-hyprland"]
        }
    ]
    property string message: ""
    property bool failed: false
    property bool checking: false
    property bool requiresResponse: false
    property bool responseVisible: false
    property string pendingResponse: ""
    property var pendingLaunchChoice: null
    property string savedSessionText: ""
    property string customCommandText: ""
    property bool cancelling: false
    property var authEvents: []
    readonly property bool available: authBackend.available
    readonly property bool usernameEditable: authBackend.state === GreetdState.Inactive && !checking
    readonly property var customCommandResult: GreeterSessions.parseCommand(customCommandText)
    readonly property var selectedSession: selectedSessionId === "custom" ? customCommandResult.error ? null : {
        id: "custom",
        name: "Custom command",
        command: customCommandResult.command
    } : sessions.find(item => item.id === selectedSessionId) || null
    readonly property string selectedCommandPreview: selectedSessionId === "custom" ? customCommandText : GreeterSessions.commandPreview(selectedSession?.command)

    Component.onCompleted: {
        if (!available && !Quickshell.env("QS_GREETER_PREVIEW_SCREEN")) {
            message = "Login service unavailable";
            failed = true;
        } else if (available && !sessionCatalog.path && !selectedSession) {
            message = "Enter a session command";
        }
    }

    function recordAuth(stage) {
        const next = authEvents.slice(-11);
        next.push({
            stage: stage,
            atMs: Date.now(),
            backendState: authBackend.state
        });
        authEvents = next;
    }

    function snapshot() {
        return {
            available: available,
            activeScreenName: activeScreenName,
            selectedSessionId: selectedSessionId,
            customCommandValid: customCommandResult.error.length === 0,
            sessions: sessions.map(item => ({
                        id: item.id,
                        name: item.name
                    })),
            backendState: authBackend.state,
            checking: checking,
            requiresResponse: requiresResponse,
            failed: failed,
            message: message,
            authEvents: authEvents.slice()
        };
    }

    function selectScreen(name) {
        if (name)
            activeScreenName = String(name);
    }

    function chooseSession(id) {
        if (id === "custom") {
            selectedSessionId = "custom";
            if (selectedSession)
                selectionSave.restart();
            return true;
        }
        const choice = sessions.find(item => item.id === id);
        if (!choice)
            return false;
        selectedSessionId = choice.id;
        selectionSave.restart();
        return true;
    }

    function setCustomCommand(text) {
        const next = String(text || "");
        if (next.length > 2048 || /[\x00-\x1f]/.test(next))
            return false;
        customCommandText = next;
        if (selectedSessionId === "custom" && selectedSession)
            selectionSave.restart();
        return true;
    }

    function saveSelection(choice) {
        if (!choice)
            return;
        sessionState.setText(JSON.stringify({
            username: username,
            sessionId: choice.id,
            command: choice.command
        }));
    }

    function submit(user, response) {
        if (!available || checking || !String(user || "").trim() || !String(response || ""))
            return false;
        const choice = selectedSession;
        if (!choice) {
            message = selectedSessionId === "custom" ? customCommandResult.error : "Choose a session";
            failed = true;
            return false;
        }
        if (requiresResponse && authBackend.state !== GreetdState.Authenticating) {
            requiresResponse = false;
            pendingResponse = "";
            failed = true;
            message = "Login was interrupted. Try again.";
            recordAuth("stale-prompt");
            return false;
        }
        if (!requiresResponse && authBackend.state !== GreetdState.Inactive)
            return false;
        username = String(user).trim();
        pendingLaunchChoice = {
            id: choice.id,
            command: choice.command.slice()
        };
        message = "";
        failed = false;
        checking = true;
        checkTimeout.restart();
        if (requiresResponse) {
            requiresResponse = false;
            recordAuth("additional-response");
            authBackend.respond(String(response));
        } else if (authBackend.state === GreetdState.Inactive) {
            pendingResponse = String(response);
            authBackend.createSession(username);
            recordAuth("started");
        }
        return true;
    }

    function cancel() {
        cancelling = true;
        if (authBackend.state !== GreetdState.Inactive)
            authBackend.cancelSession();
        cancelling = false;
        pendingResponse = "";
        pendingLaunchChoice = null;
        checking = false;
        checkTimeout.stop();
        requiresResponse = false;
        message = "Check cancelled. Try again.";
        failed = false;
        recordAuth("cancelled");
    }

    function previewState(state) {
        if (available || ["idle", "checking", "failed"].indexOf(state) < 0)
            return false;
        checking = state === "checking";
        failed = state === "failed";
        message = state === "failed" ? "Wrong password. Try again." : "";
        if (checking)
            checkTimeout.restart();
        else
            checkTimeout.stop();
        recordAuth("preview-" + state);
        return true;
    }

    FileView {
        id: sessionCatalog
        path: Quickshell.env("QS_GREETER_SESSION_FILE") || ""
        printErrors: false
        onLoaded: {
            root.sessions = GreeterSessions.fromCatalog(text(), root.sessions);
            const saved = GreeterSessions.savedChoice(root.savedSessionText, root.sessions);
            root.selectedSessionId = saved.sessionId;
            root.customCommandText = saved.customCommandText;
            if (root.sessions.length === 0) {
                root.message = "Enter a session command";
                root.failed = false;
            }
        }
        onLoadFailed: {
            if (root.available) {
                root.message = "Session list unavailable. Enter a command.";
                root.failed = false;
            }
        }
    }

    FileView {
        id: sessionState
        path: Quickshell.statePath("greeter-session.json")
        printErrors: false
        blockWrites: true
        onLoaded: {
            root.savedSessionText = text();
            const saved = GreeterSessions.savedChoice(root.savedSessionText, root.sessions);
            root.username = saved.username;
            root.selectedSessionId = saved.sessionId;
            root.customCommandText = saved.customCommandText;
        }
    }

    Connections {
        target: root.authBackend

        function onStateChanged() {
            if (root.authBackend.state !== GreetdState.Inactive || root.cancelling || !root.checking && !root.requiresResponse)
                return;
            root.pendingResponse = "";
            root.pendingLaunchChoice = null;
            root.checking = false;
            root.requiresResponse = false;
            checkTimeout.stop();
            root.failed = true;
            root.message = "Login was interrupted. Try again.";
            root.recordAuth("backend-inactive");
        }

        function onAuthMessage(prompt, error, responseRequired, echoResponse) {
            root.recordAuth(responseRequired ? "prompt" : error ? "auth-message-error" : "auth-message");
            if (error) {
                root.message = prompt;
                root.failed = true;
            }
            if (!responseRequired)
                return;
            if (root.pendingResponse) {
                const response = root.pendingResponse;
                root.pendingResponse = "";
                root.authBackend.respond(response);
                root.recordAuth("response-sent");
                return;
            }
            root.checking = false;
            checkTimeout.stop();
            root.requiresResponse = true;
            root.responseVisible = echoResponse;
            root.message = prompt || "Enter your response";
            root.failed = false;
            root.recordAuth("more-response-needed");
        }

        function onAuthFailure(reason) {
            root.recordAuth("auth-failed");
            root.pendingResponse = "";
            root.pendingLaunchChoice = null;
            root.checking = false;
            checkTimeout.stop();
            root.requiresResponse = false;
            root.failed = true;
            root.message = reason || "Login failed. Try again.";
        }

        function onReadyToLaunch() {
            root.recordAuth("ready-to-launch");
            const choice = root.pendingLaunchChoice;
            if (!choice || !Array.isArray(choice.command) || choice.command.length === 0) {
                root.cancel();
                root.message = "Choose a session";
                root.failed = true;
                return;
            }
            root.checking = true;
            checkTimeout.restart();
            root.authBackend.launch(choice.command);
        }

        function onLaunched() {
            root.recordAuth("launched");
            checkTimeout.stop();
            root.checking = false;
            const choice = root.pendingLaunchChoice;
            if (!choice)
                return;
            selectionSave.stop();
            root.saveSelection(choice);
            root.pendingLaunchChoice = null;
        }

        function onError(reason) {
            root.recordAuth("backend-error");
            root.pendingResponse = "";
            root.pendingLaunchChoice = null;
            root.checking = false;
            checkTimeout.stop();
            root.requiresResponse = false;
            root.message = reason || "Login is unavailable";
            root.failed = true;
        }
    }

    Timer {
        id: selectionSave
        interval: 500
        onTriggered: root.saveSelection(root.selectedSession)
    }

    Timer {
        id: checkTimeout
        interval: 15000
        onTriggered: {
            root.recordAuth("timed-out");
            root.cancel();
            root.message = "Login timed out. Try again.";
            root.failed = true;
        }
    }
}
