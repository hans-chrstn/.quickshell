pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import qs.services.shell
import qs.services.notifications
import qs.services.privacy
import "ShareSessionModel.js" as ShareSessionModel

Singleton {
    id: root

    property var request: null
    property var requestSocket: null
    property var closingSockets: []
    property string targetScreenName: ""
    property string regionScreenName: ""
    property bool regionMode: false
    property bool rememberChoice: false
    property bool closing: false
    property var candidate: null
    property bool suppressPopupsChoice: false
    property var baselineSharePaths: []
    property var sessionSharePaths: []
    property var pendingResponse: null
    readonly property bool active: request !== null
    readonly property string socketPath: Quickshell.env("QS_SCREEN_PICKER_SOCKET_PATH") || (Quickshell.env("XDG_RUNTIME_DIR") || "") + "/inspire-screen-picker.sock"

    function receive(socket, line) {
        let parsed;
        try {
            parsed = JSON.parse(line);
        } catch (error) {
            socket.respond("{}");
            return;
        }
        if (!parsed || !Array.isArray(parsed.outputs) || !Array.isArray(parsed.windows) || active) {
            socket.respond("{}");
            return;
        }
        TransientUiCoordinator.closeAll("screen-picker");
        requestSocket = socket;
        request = parsed;
        closing = false;
        rememberChoice = !!parsed.allowToken;
        const allowedScreens = parsed.outputs.map(output => output.name).filter(name => Quickshell.screens.some(screen => screen.name === name));
        const preferred = allowedScreens.includes(parsed.initiatingOutput) ? parsed.initiatingOutput : allowedScreens.length === 1 ? allowedScreens[0] : "";
        const fallback = ScreenService.resolve(preferred);
        targetScreenName = allowedScreens.length > 0 && !allowedScreens.includes(fallback) ? allowedScreens[0] : fallback;
        regionScreenName = "";
        regionMode = false;
        candidate = null;
        suppressPopupsChoice = false;
    }

    function preview(screenName) {
        if (active)
            return false;
        requestSocket = null;
        request = {
            outputs: Quickshell.screens.map(screen => ({
                        name: screen.name,
                        width: screen.width,
                        height: screen.height
                    })),
            windows: [],
            allowToken: false,
            initiatingOutput: screenName || ""
        };
        rememberChoice = false;
        closing = false;
        targetScreenName = ScreenService.resolve(screenName || "");
        candidate = null;
        suppressPopupsChoice = false;
        return true;
    }

    function prepare(type, id, region) {
        if (!active || closing || !["screen", "window", "region"].includes(type))
            return false;
        const list = type === "window" ? request.windows : request.outputs;
        const source = (list || []).find(item => String(type === "window" ? item.id : item.name) === String(id));
        if (!source)
            return false;
        if (type === "region") {
            const box = region || ({});
            if (![box.x, box.y, box.width, box.height].every(Number.isInteger) || box.x < 0 || box.y < 0 || box.width < 4 || box.height < 4 || box.x + box.width > Number(source.width) || box.y + box.height > Number(source.height))
                return false;
        }
        candidate = Object.assign({
            type: type,
            id: String(id)
        }, region || ({}));
        regionMode = false;
        regionScreenName = "";
        return true;
    }

    function back() {
        candidate = null;
    }

    function confirm() {
        if (!candidate)
            return false;
        select(candidate.type, candidate.id, candidate);
        return true;
    }

    function finishSuppression() {
        sessionSharePaths = [];
        baselineSharePaths = [];
        NotificationService.sharePopupsSuppressed = false;
        shareStartTimer.stop();
        shareEndTimer.stop();
    }

    function beginSuppression() {
        baselineSharePaths = PrivacyActivityService.sharePathKeys.slice();
        sessionSharePaths = [];
        NotificationService.sharePopupsSuppressed = true;
        shareStartTimer.restart();
    }

    function reconcileSharePaths() {
        if (!NotificationService.sharePopupsSuppressed)
            return;
        const activePaths = PrivacyActivityService.sharePathKeys;
        if (!sessionSharePaths.length) {
            const added = ShareSessionModel.newPaths(baselineSharePaths, activePaths);
            if (added.length) {
                sessionSharePaths = added;
                shareStartTimer.stop();
            }
        } else if (!ShareSessionModel.tracksActivePath(sessionSharePaths, activePaths)) {
            const replacement = ShareSessionModel.newPaths(baselineSharePaths, activePaths);
            if (replacement.length) {
                sessionSharePaths = replacement;
                shareEndTimer.stop();
            } else {
                shareEndTimer.restart();
            }
        } else {
            shareEndTimer.stop();
        }
    }

    function select(type, id, region) {
        if (!active || closing)
            return;
        pendingResponse = Object.assign({
            type: type,
            id: id,
            remember: rememberChoice
        }, region || {});
        closing = true;
        finishTimer.restart();
    }

    function finish() {
        const socket = requestSocket;
        const shouldSuppress = socket?.connected && pendingResponse?.type !== "cancel" && suppressPopupsChoice;
        requestSocket = null;
        if (socket?.connected)
            socket.respond(JSON.stringify(pendingResponse || {}));
        if (shouldSuppress)
            beginSuppression();
        request = null;
        targetScreenName = "";
        regionMode = false;
        regionScreenName = "";
        pendingResponse = null;
        candidate = null;
        suppressPopupsChoice = false;
        closing = false;
    }

    function startRegion(screenName) {
        if (!active || !(request.outputs || []).some(output => output.name === screenName))
            return;
        regionScreenName = screenName;
        regionMode = true;
    }

    function cancelRegion() {
        regionMode = false;
        regionScreenName = "";
    }

    function cancel() {
        if (candidate) {
            back();
            return;
        }
        select("cancel", "");
    }

    Connections {
        target: PrivacyActivityService
        function onSharePathKeysChanged() {
            root.reconcileSharePaths();
        }
    }

    Timer {
        id: shareStartTimer
        interval: 10000
        onTriggered: root.finishSuppression()
    }

    Timer {
        id: shareEndTimer
        interval: 650
        onTriggered: if (!ShareSessionModel.tracksActivePath(root.sessionSharePaths, PrivacyActivityService.sharePathKeys))
            root.finishSuppression()
    }

    SocketServer {
        active: Quickshell.env("XDG_RUNTIME_DIR").length > 0
        path: root.socketPath
        handler: Socket {
            id: connection
            function respond(message) {
                write(message + "\n");
                flush();
                root.closingSockets = root.closingSockets.concat([connection]);
                closeTimer.restart();
            }
            parser: SplitParser {
                onRead: data => root.receive(connection, data)
            }
            onConnectionStateChanged: if (!connected && root.requestSocket === connection)
                root.select("cancel", "")
        }
    }

    Timer {
        id: finishTimer
        interval: Design.reducedMotion ? 0 : Design.motionTravelDuration
        onTriggered: root.finish()
    }

    Timer {
        id: closeTimer
        interval: 80
        onTriggered: {
            for (const socket of root.closingSockets) {
                if (socket?.connected)
                    socket.connected = false;
            }
            root.closingSockets = [];
        }
    }
}
