pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import "GreeterSessions.js" as GreeterSessions

Singleton {
    id: root

    property string activeScreenName: Quickshell.env("QS_GREETER_PREVIEW_SCREEN") || Quickshell.screens[0]?.name || ""
    property string username: ""
    property string selectedSessionId: sessions[0]?.id || ""
    property var sessions: Greetd.available ? [] : [
        {
            id: "hyprland",
            name: "Hyprland",
            command: ["Hyprland"]
        }
    ]
    property string message: ""
    property bool failed: false
    property bool checking: false
    property bool requiresResponse: false
    property bool responseVisible: false
    property string pendingResponse: ""
    property string savedSessionText: ""
    readonly property bool available: Greetd.available
    readonly property var selectedSession: sessions.find(item => item.id === selectedSessionId) || sessions[0]

    function selectScreen(name) {
        if (name)
            activeScreenName = String(name);
    }

    function chooseSession(id) {
        const choice = sessions.find(item => item.id === id);
        if (!choice)
            return false;
        selectedSessionId = choice.id;
        return true;
    }

    function submit(user, response) {
        if (!available || sessions.length === 0 || checking || !String(user || "").trim() || !String(response || ""))
            return false;
        username = String(user).trim();
        message = "";
        failed = false;
        checking = true;
        checkTimeout.restart();
        if (requiresResponse) {
            requiresResponse = false;
            Greetd.respond(String(response));
        } else if (Greetd.state === GreetdState.Inactive) {
            pendingResponse = String(response);
            Greetd.createSession(username);
        } else {
            checking = false;
            checkTimeout.stop();
            return false;
        }
        return true;
    }

    function cancel() {
        if (Greetd.state !== GreetdState.Inactive)
            Greetd.cancelSession();
        pendingResponse = "";
        checking = false;
        checkTimeout.stop();
        requiresResponse = false;
        message = "Check cancelled. Try again.";
        failed = false;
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
        return true;
    }

    FileView {
        id: sessionCatalog
        path: Quickshell.env("QS_GREETER_SESSION_FILE") || ""
        printErrors: false
        onLoaded: {
            root.sessions = GreeterSessions.fromCatalog(text(), root.sessions);
            root.selectedSessionId = GreeterSessions.savedChoice(root.savedSessionText, root.sessions).sessionId;
            if (root.sessions.length === 0) {
                root.message = "No login sessions are available";
                root.failed = true;
            }
        }
        onLoadFailed: {
            if (root.available) {
                root.message = "Login sessions could not be loaded";
                root.failed = true;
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
        }
    }

    Connections {
        target: Greetd

        function onAuthMessage(prompt, error, responseRequired, echoResponse) {
            if (error) {
                root.message = prompt;
                root.failed = true;
            }
            if (!responseRequired)
                return;
            if (root.pendingResponse) {
                const response = root.pendingResponse;
                root.pendingResponse = "";
                Greetd.respond(response);
                return;
            }
            root.checking = false;
            checkTimeout.stop();
            root.requiresResponse = true;
            root.responseVisible = echoResponse;
            root.message = prompt || "Enter your response";
        }

        function onAuthFailure(reason) {
            root.pendingResponse = "";
            root.checking = false;
            checkTimeout.stop();
            root.requiresResponse = false;
            root.failed = true;
            root.message = reason || "Login failed. Try again.";
        }

        function onReadyToLaunch() {
            const choice = root.selectedSession;
            if (!choice || !Array.isArray(choice.command) || choice.command.length === 0) {
                root.cancel();
                root.message = "Choose a session";
                root.failed = true;
                return;
            }
            root.checking = true;
            checkTimeout.restart();
            Greetd.launch(choice.command);
        }

        function onLaunched() {
            checkTimeout.stop();
            root.checking = false;
            sessionState.setText(JSON.stringify({
                username: root.username,
                sessionId: root.selectedSession.id,
                command: root.selectedSession.command
            }));
        }

        function onError(reason) {
            root.pendingResponse = "";
            root.checking = false;
            checkTimeout.stop();
            root.requiresResponse = false;
            root.message = reason || "Login is unavailable";
            root.failed = true;
        }
    }

    Timer {
        id: checkTimeout
        interval: 15000
        onTriggered: {
            root.cancel();
            root.message = "Login timed out. Try again.";
            root.failed = true;
        }
    }
}
