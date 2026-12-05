pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.services.shell

Singleton {
    id: root

    property var request: null
    property var requestSocket: null
    property var closingSockets: []
    property string targetScreenName: ""
    property bool closing: false
    readonly property bool active: request !== null
    readonly property string socketPath: Quickshell.env("QS_FILECHOOSER_SOCKET_PATH") || (Quickshell.env("XDG_RUNTIME_DIR") || "") + "/inspire-filechooser.sock"

    function reject(socket, code) {
        socket.respond(JSON.stringify({
            response: 2,
            error: code
        }));
    }

    function scheduleClose(socket) {
        closingSockets = closingSockets.concat([socket]);
        closeTimer.restart();
    }

    function receive(socket, line) {
        if (line.length > 65536) {
            reject(socket, "request-too-large");
            return;
        }
        let incoming;
        try {
            incoming = JSON.parse(line);
        } catch (error) {
            reject(socket, "invalid-request");
            return;
        }
        if (!incoming || !["open", "save", "save-files"].includes(incoming.mode)) {
            reject(socket, "invalid-mode");
            return;
        }
        if (active) {
            reject(socket, "busy");
            return;
        }
        TransientUiCoordinator.closeAll("file-chooser");
        closing = false;
        requestSocket = socket;
        request = incoming;
        targetScreenName = ScreenService.resolve("");
    }

    function preview(mode, screenName) {
        if (active || !["open", "save", "save-files"].includes(mode))
            return false;
        requestSocket = null;
        closing = false;
        request = {
            id: "preview",
            mode: mode,
            title: mode === "open" ? "Open File" : mode === "save" ? "Save File" : "Save Files",
            folder: Quickshell.env("HOME") || "/",
            name: "untitled.txt",
            multiple: false,
            directory: false,
            filters: []
        };
        targetScreenName = ScreenService.resolve(screenName || "");
        return true;
    }

    function finish(paths, response, filterIndex, choices) {
        if (!active || closing)
            return;
        const socket = requestSocket;
        requestSocket = null;
        closing = true;
        if (socket?.connected) {
            socket.respond(JSON.stringify({
                response: response,
                paths: paths || [],
                filterIndex: filterIndex || 0,
                choices: choices || {}
            }));
        }
        retireTimer.restart();
    }

    function cancel() {
        finish([], 1, 0);
    }

    function snapshot() {
        return {
            active: active,
            mode: request?.mode || "",
            targetScreenName: targetScreenName,
            preview: request?.id === "preview"
        };
    }

    SocketServer {
        active: Quickshell.env("XDG_RUNTIME_DIR").length > 0
        path: root.socketPath
        handler: Socket {
            id: connection
            function respond(message) {
                write(message + "\n");
                flush();
                root.scheduleClose(connection);
            }
            parser: SplitParser {
                onRead: data => root.receive(connection, data)
            }
            onConnectionStateChanged: {
                if (!connected && root.requestSocket === connection)
                    root.cancel();
            }
        }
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

    Timer {
        id: retireTimer
        interval: 220
        onTriggered: {
            root.request = null;
            root.targetScreenName = "";
            root.closing = false;
        }
    }
}
