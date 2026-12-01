pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import qs.components.lock
import qs.services.power
import qs.services.time

Singleton {
    id: root

    property bool previewOpened: false
    property string previewScreenName: ""
    property bool previewPasswordShown: false
    property bool previewNotificationsExpanded: false
    property int previewNotificationIndex: 0
    property bool previewFailureShown: false
    property bool previewCheckingShown: false
    property bool previewRecoveryConfirm: false
    property string activeScreenName: ""
    property bool attempting: false
    property bool awaitingResponse: false
    property bool unlockAuthorized: false
    property bool savedWatchFiles: true
    property string pendingPassword: ""
    property string message: ""
    property bool failed: false
    property var authEvents: []
    readonly property bool locked: sessionLock.locked
    readonly property bool secure: sessionLock.secure
    readonly property bool busy: attempting && !awaitingResponse
    readonly property bool recoveryAvailable: Boolean(Quickshell.env("XDG_SESSION_ID"))

    function recordAuth(stage) {
        const next = authEvents.slice(-11);
        next.push({
            stage: stage,
            atMs: Date.now(),
            secure: sessionLock.secure,
            pamActive: pam.active
        });
        authEvents = next;
    }

    function selectScreen(screenName) {
        if (screenName)
            activeScreenName = String(screenName);
    }

    function preview(screenName) {
        if (locked)
            return false;
        previewScreenName = String(screenName || Quickshell.screens[0]?.name || "");
        if (!previewScreenName)
            return false;
        previewOpened = true;
        previewPasswordShown = false;
        previewNotificationsExpanded = false;
        previewNotificationIndex = 0;
        previewFailureShown = false;
        previewCheckingShown = false;
        previewRecoveryConfirm = false;
        ClockService.setConsumer("lock-preview", true);
        PowerStateService.setConsumer("lock-preview", true);
        return true;
    }

    function closePreview() {
        previewOpened = false;
        previewPasswordShown = false;
        previewNotificationsExpanded = false;
        previewNotificationIndex = 0;
        previewFailureShown = false;
        previewCheckingShown = false;
        previewRecoveryConfirm = false;
        ClockService.setConsumer("lock-preview", false);
        PowerStateService.setConsumer("lock-preview", false);
    }

    function showPreviewPassword(value) {
        if (!previewOpened)
            return false;
        previewPasswordShown = Boolean(value);
        return true;
    }

    function showPreviewNotifications(value) {
        if (!previewOpened)
            return false;
        previewNotificationsExpanded = Boolean(value);
        return true;
    }

    function showPreviewNotificationIndex(index) {
        if (!previewOpened || !Number.isInteger(index) || index < 0)
            return false;
        previewNotificationIndex = index;
        return true;
    }

    function showPreviewFailure(value) {
        if (!previewOpened)
            return false;
        previewFailureShown = Boolean(value);
        return true;
    }

    function showPreviewChecking(value) {
        if (!previewOpened)
            return false;
        previewCheckingShown = Boolean(value);
        return true;
    }

    function showPreviewRecoveryConfirm(value) {
        if (!previewOpened)
            return false;
        previewRecoveryConfirm = Boolean(value);
        return true;
    }

    function lock() {
        if (locked || Quickshell.screens.length === 0)
            return false;
        closePreview();
        savedWatchFiles = Quickshell.watchFiles;
        Quickshell.watchFiles = false;
        message = "";
        failed = false;
        unlockAuthorized = false;
        activeScreenName = Hyprland.focusedMonitor?.name || Quickshell.screens[0]?.name || "";
        sessionLock.locked = true;
        recordAuth("lock-requested");
        acquisitionTimeout.restart();
        ClockService.setConsumer("session-lock", true);
        PowerStateService.setConsumer("session-lock", true);
        return true;
    }

    function submit(password) {
        if (!secure || unlockAuthorized || !password)
            return false;
        if (attempting) {
            if (!awaitingResponse)
                return false;
            awaitingResponse = false;
            authenticationTimeout.restart();
            recordAuth("additional-response");
            pam.respond(String(password));
            return true;
        }
        message = "";
        failed = false;
        pendingPassword = String(password);
        attempting = true;
        awaitingResponse = false;
        authenticationTimeout.restart();
        if (!pam.start()) {
            pendingPassword = "";
            attempting = false;
            awaitingResponse = false;
            authenticationTimeout.stop();
            message = "Authentication is unavailable";
            failed = true;
            recordAuth("start-failed");
            return false;
        }
        recordAuth("started");
        return true;
    }

    function resetAuthentication() {
        pendingPassword = "";
        attempting = false;
        awaitingResponse = false;
        authenticationTimeout.stop();
        if (pam.active)
            pam.abort();
    }

    function cancelAuthentication() {
        if (!locked || !attempting)
            return false;
        resetAuthentication();
        message = "Check cancelled. Try again.";
        failed = false;
        recordAuth("cancelled");
        return true;
    }

    function signOut() {
        if (!locked || !secure || !recoveryAvailable)
            return false;
        resetAuthentication();
        signOutProcess.running = true;
        return true;
    }

    function snapshot() {
        return {
            locked: locked,
            secure: secure,
            previewOpened: previewOpened,
            previewScreenName: previewScreenName,
            attempting: attempting,
            awaitingResponse: awaitingResponse,
            pamActive: pam.active,
            pamResponseRequired: pam.responseRequired,
            pamConfig: pam.config,
            failed: failed,
            message: message,
            authEvents: authEvents.slice()
        };
    }

    PamContext {
        id: pam
        config: Quickshell.env("QS_LOCK_PAM_DIRECTORY") ? "quickshell-lock" : "swaylock"
        configDirectory: Quickshell.env("QS_LOCK_PAM_DIRECTORY") || "/etc/pam.d"

        onPamMessage: {
            if (!root.attempting)
                return;
            root.recordAuth(responseRequired ? "prompt" : messageIsError ? "pam-error-message" : "pam-message");
            if (responseRequired && root.pendingPassword) {
                const response = root.pendingPassword;
                root.pendingPassword = "";
                respond(response);
                root.recordAuth("response-sent");
            } else if (responseRequired) {
                root.awaitingResponse = true;
                root.message = message || "Enter your response";
                root.failed = false;
                root.recordAuth("more-response-needed");
            } else if (message) {
                root.message = message;
                root.failed = messageIsError;
            }
        }

        onCompleted: result => {
            const mayUnlock = root.attempting && root.secure;
            root.recordAuth(result === PamResult.Success ? "completed-success" : result === PamResult.Error ? "completed-error" : "completed-failed");
            root.pendingPassword = "";
            root.attempting = false;
            root.awaitingResponse = false;
            authenticationTimeout.stop();
            if (!mayUnlock)
                return;
            if (result === PamResult.Success) {
                root.unlockAuthorized = true;
                root.message = "";
                root.failed = false;
                unlockDelay.restart();
            } else {
                root.message = result === PamResult.Error ? "Authentication is unavailable. Try again." : "Wrong password. Try again.";
                root.failed = true;
            }
        }
    }

    WlSessionLock {
        id: sessionLock

        onSecureChanged: {
            root.recordAuth(secure ? "secure" : "secure-lost");
            if (secure)
                acquisitionTimeout.stop();
        }
        onLockedChanged: {
            if (locked)
                return;
            root.resetAuthentication();
            root.unlockAuthorized = false;
            root.message = "";
            root.failed = false;
            Quickshell.watchFiles = root.savedWatchFiles;
            ClockService.setConsumer("session-lock", false);
            PowerStateService.setConsumer("session-lock", false);
        }

        WlSessionLockSurface {
            id: lockSurface
            color: "#101216"

            LockScreenView {
                anchors.fill: parent
                screenName: lockSurface.screen?.name || ""
                secure: root.secure
                busy: root.busy
                awaitingResponse: root.awaitingResponse
                authMessage: root.message
                authFailed: root.failed
                interactive: lockSurface.screen?.name === root.activeScreenName
                recoveryAvailable: root.recoveryAvailable
                onScreenActivated: screenName => root.selectScreen(screenName)
                onSubmitRequested: password => root.submit(password)
                onCancelRequested: root.cancelAuthentication()
                onSignOutRequested: root.signOut()
            }
        }
    }

    Timer {
        id: acquisitionTimeout
        interval: 5000
        onTriggered: {
            if (sessionLock.secure)
                return;
            sessionLock.locked = false;
            root.message = "The compositor could not start the lock screen";
            root.failed = true;
        }
    }

    Timer {
        id: authenticationTimeout
        interval: 8000
        onTriggered: {
            root.resetAuthentication();
            root.message = "Authentication timed out. Try again.";
            root.failed = true;
            root.recordAuth("timed-out");
        }
    }

    Timer {
        id: unlockDelay
        interval: 180
        onTriggered: {
            if (root.unlockAuthorized && sessionLock.secure)
                sessionLock.locked = false;
        }
    }

    Process {
        id: signOutProcess
        command: ["loginctl", "terminate-session", Quickshell.env("XDG_SESSION_ID") || ""]
        onExited: exitCode => {
            if (exitCode !== 0) {
                root.message = "Sign out failed. Switch to a text console with Ctrl+Alt+F2.";
                root.failed = true;
            }
        }
    }
}
