pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.services.shell
import qs.services.wallpaper

Singleton {
    id: root

    property var request: null
    property var requestSocket: null
    property var queued: []
    property var closingSockets: []
    property string targetScreenName: ""
    property string selectedAppId: ""
    property var selectedChoices: ({})
    property string searchText: ""
    property string launcherName: ""
    property string printDestination: "file"
    property string printOutputPath: ""
    property string printCopies: "1"
    property string printOrientation: "portrait"
    property string printDuplex: "simplex"
    property string printRanges: ""
    property string printPageMode: "all"
    property bool printReplace: false
    property string error: ""
    property bool closing: false
    readonly property bool active: request !== null
    readonly property string socketPath: Quickshell.env("QS_PORTAL_DIALOG_SOCKET_PATH") || (Quickshell.env("XDG_RUNTIME_DIR") || "") + "/inspire-portal-dialog.sock"

    function respond(socket, response, results) {
        if (!socket?.connected)
            return;
        socket.write(JSON.stringify({
            response: response,
            results: results || {}
        }) + "\n");
        socket.flush();
        closingSockets = closingSockets.concat([socket]);
        closeTimer.restart();
    }

    function activate(entry) {
        const outputName = entry.screenName || ScreenService.resolve("");
        TransientUiCoordinator.closeAll("portal-dialog");
        requestSocket = entry.socket;
        const data = entry.data;
        if (data.kind === "app-chooser")
            data.apps = appDetails(data.apps || []);
        request = data;
        targetScreenName = outputName;
        selectedAppId = request.kind === "app-chooser" && request.apps.some(app => app.id === request.lastChoice) ? request.lastChoice : request.kind === "app-chooser" ? request.apps[0]?.id || "" : "";
        const defaults = ({});
        for (const choice of request.choices || [])
            defaults[choice.id] = choice.selected;
        selectedChoices = defaults;
        searchText = "";
        launcherName = String(data.name || "");
        printDestination = String(data.printer || (data.allowPdf ? "file" : data.printers?.[0] || ""));
        printOutputPath = String(data.outputPath || "");
        printCopies = String(data.copies || 1);
        printOrientation = data.orientation === "landscape" ? "landscape" : "portrait";
        printDuplex = ["vertical", "horizontal"].includes(data.duplex) ? data.duplex : "simplex";
        printRanges = String(data.pageRanges || "");
        printPageMode = ["all", "current", "selection", "ranges"].includes(data.printPages) ? data.printPages : "all";
        printReplace = false;
        error = "";
        closing = false;
    }

    function appDetails(allowed) {
        const installed = DesktopEntries.applications.values;
        return allowed.map(raw => {
            const id = typeof raw === "string" ? raw : String(raw.id || "");
            const entry = installed.find(app => app.id === id || app.id + ".desktop" === id || app.id === id + ".desktop");
            return {
                id: id,
                name: entry?.name || raw.name || id.replace(/\.desktop$/, ""),
                icon: entry?.icon || raw.icon || ""
            };
        });
    }

    function receive(socket, line) {
        if (line.length > 512000) {
            respond(socket, 2, {});
            return;
        }
        let data;
        try {
            data = JSON.parse(line);
        } catch (failure) {
            respond(socket, 2, {});
            return;
        }
        if (data?.event === "update") {
            if (requestSocket === socket && request?.kind === "app-chooser") {
                const allowed = appDetails(Array.isArray(data.apps) ? data.apps.slice(0, 128) : []);
                request = Object.assign({}, request, {
                    apps: allowed
                });
                if (!allowed.some(app => app.id === selectedAppId))
                    selectedAppId = allowed[0]?.id || "";
            }
            return;
        }
        if (data?.event === "cancel") {
            if (requestSocket === socket)
                cancel();
            queued = queued.filter(entry => entry.socket !== socket);
            return;
        }
        if (!["app-chooser", "access", "wallpaper", "account", "dynamic-launcher", "print-prepare", "print-submit"].includes(data?.kind)) {
            respond(socket, 2, {});
            return;
        }
        if (active || closing) {
            if (queued.length >= 4) {
                respond(socket, 2, {});
                return;
            }
            queued = queued.concat([
                {
                    socket: socket,
                    data: data,
                    screenName: ScreenService.resolve("")
                }
            ]);
            return;
        }
        activate({
            socket: socket,
            data: data,
            screenName: ScreenService.resolve("")
        });
    }

    function finish(response, results) {
        if (!active || closing)
            return false;
        respond(requestSocket, response, results);
        requestSocket = null;
        closing = true;
        retireTimer.restart();
        return true;
    }

    function cancel() {
        return finish(1, {});
    }

    function acceptApp() {
        if (request?.kind !== "app-chooser" || !request.apps.some(app => app.id === selectedAppId))
            return false;
        return finish(0, {
            choice: selectedAppId
        });
    }

    function grant() {
        if (request?.kind !== "access")
            return false;
        return finish(0, {
            choices: selectedChoices
        });
    }

    function shareAccount() {
        if (request?.kind !== "account")
            return false;
        return finish(0, {});
    }

    function installLauncher() {
        if (request?.kind !== "dynamic-launcher")
            return false;
        const name = launcherName.trim();
        if (!name || name.length > 160 || /[\r\n]/.test(name)) {
            error = "Enter a launcher name.";
            return false;
        }
        return finish(0, {
            name: name
        });
    }

    function acceptPrint() {
        if (!["print-prepare", "print-submit"].includes(request?.kind))
            return false;
        const copies = Number(printCopies);
        if (!Number.isInteger(copies) || copies < 1 || copies > 99) {
            error = "Enter 1 to 99 copies.";
            return false;
        }
        if (printDestination === "file") {
            if (!request.allowPdf || !printOutputPath.startsWith("/") || !printOutputPath.toLowerCase().endsWith(".pdf")) {
                error = "Choose a PDF file.";
                return false;
            }
        } else if (!(request.printers || []).includes(printDestination)) {
            error = "Choose an available printer.";
            return false;
        }
        const pageMode = request.kind === "print-submit" && printDestination === "file" ? "all" : printPageMode;
        if (pageMode === "ranges" && !/^\d+(?:-\d+)?(?:,\d+(?:-\d+)?)*$/.test(printRanges)) {
            error = "Use page ranges such as 1-3,5.";
            return false;
        }
        return finish(0, {
            printer: printDestination,
            outputPath: printOutputPath,
            replace: printReplace,
            copies: copies,
            orientation: printOrientation,
            duplex: printDuplex,
            pageMode: pageMode,
            pageRanges: pageMode === "ranges" ? printRanges : ""
        });
    }

    function applyWallpaper() {
        if (request?.kind !== "wallpaper")
            return false;
        const path = String(request.path || "");
        const target = request.target;
        if (!WallpaperAssignmentService.validWallpaper(path)) {
            error = "This image cannot be used as a wallpaper.";
            return false;
        }
        const oldDesktop = WallpaperAssignmentService.globalWallpaper;
        const oldScreens = WallpaperAssignmentService.screenWallpapers;
        if (target === "background" || target === "both") {
            if (!WallpaperAssignmentService.setGlobal(path)) {
                error = WallpaperAssignmentService.error || "Wallpaper could not be changed.";
                return false;
            }
        }
        if (target === "lockscreen" || target === "both") {
            if (!WallpaperAssignmentService.setLock(path)) {
                if (target === "both") {
                    WallpaperAssignmentService.globalWallpaper = oldDesktop;
                    WallpaperAssignmentService.screenWallpapers = oldScreens;
                }
                error = WallpaperAssignmentService.error || "Lock screen wallpaper could not be changed.";
                return false;
            }
        }
        error = "";
        return finish(0, {});
    }

    function preview(kind, screenName) {
        if (active || closing || !["app-chooser", "access", "wallpaper", "account", "dynamic-launcher", "print-prepare", "print-submit"].includes(kind))
            return false;
        const data = kind === "app-chooser" ? {
            kind: kind,
            appId: "org.example.Editor",
            filename: "Design.png",
            contentType: "image/png",
            lastChoice: "thunar.desktop",
            apps: [
                {
                    id: "thunar.desktop",
                    name: "Thunar",
                    icon: "org.xfce.thunar"
                },
                {
                    id: "glide.desktop",
                    name: "Glide",
                    icon: "glide"
                },
                {
                    id: "vivaldi-stable.desktop",
                    name: "Vivaldi",
                    icon: "vivaldi"
                }
            ]
        } : kind === "access" ? {
            kind: kind,
            appId: "org.example.Meeting",
            title: "Allow microphone access?",
            subtitle: "Meeting wants to use your microphone",
            body: "Your voice will be available to this application while access is active.",
            denyLabel: "Deny",
            grantLabel: "Allow",
            choices: [
                {
                    id: "duration",
                    label: "Access duration",
                    items: [
                        {
                            id: "once",
                            label: "This time"
                        },
                        {
                            id: "session",
                            label: "This session"
                        }
                    ],
                    selected: "once"
                }
            ]
        } : kind === "account" ? {
            kind: kind,
            appId: "org.example.Recipes",
            userId: "jin",
            userName: "Jin",
            userImage: "",
            reason: "Add your name to recipes you share."
        } : kind === "dynamic-launcher" ? {
            kind: kind,
            appId: "org.example.Browser",
            name: "Music Library",
            target: "https://music.example.com",
            launcherType: 2,
            editableName: true
        } : kind.startsWith("print-") ? {
            kind: kind,
            appId: "org.example.Editor",
            title: "Design proof",
            printers: ["Office", "Studio"],
            printer: Quickshell.env("QS_PORTAL_PRINT_PREVIEW_DESTINATION") === "file" ? "file" : "Office",
            copies: 1,
            orientation: "portrait",
            duplex: "simplex",
            pageRanges: "",
            printPages: "all",
            hasCurrentPage: true,
            hasSelectedPages: true,
            outputPath: (Quickshell.env("HOME") || "/tmp") + "/Design proof.pdf",
            allowPdf: true
        } : {
            kind: kind,
            appId: "org.example.Images",
            title: "Set wallpaper",
            path: Quickshell.env("QS_PORTAL_WALLPAPER_PREVIEW") || "",
            target: "background"
        };
        activate({
            socket: null,
            data: data
        });
        targetScreenName = ScreenService.resolve(screenName || "");
        return true;
    }

    SocketServer {
        active: Quickshell.env("XDG_RUNTIME_DIR").length > 0
        path: root.socketPath
        handler: Socket {
            id: connection
            parser: SplitParser {
                onRead: data => root.receive(connection, data)
            }
            onConnectionStateChanged: {
                if (connected)
                    return;
                if (root.requestSocket === connection)
                    root.cancel();
                root.queued = root.queued.filter(entry => entry.socket !== connection);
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
            const next = root.queued.find(entry => entry.socket?.connected);
            root.queued = root.queued.filter(entry => entry !== next && entry.socket?.connected);
            if (next)
                root.activate(next);
        }
    }
}
