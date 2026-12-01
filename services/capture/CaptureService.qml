pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root

    signal hideRequested
    signal destinationRequested

    property string targetScreenName: ""
    property string mode: "screenshot"
    property bool regionEnabled: false
    property int regionX: 0
    property int regionY: 0
    property int regionWidth: 640
    property int regionHeight: 360
    property string imageFormat: "png"
    property int jpegQuality: 90
    property bool includePointer: false
    property int frameRate: 60
    property bool includeAudio: false
    property int delaySeconds: 0
    property string phase: "idle"
    property string error: ""
    property string resultPath: ""
    property string activePath: ""
    property bool stopRequested: false
    property bool cancelRequested: false
    property bool pickingRegion: false
    property bool selectionReady: false
    property string destinationOverride: ""
    property string actionAfterSave: "save"
    signal regionPicked(string screenName)
    readonly property var selectedScreen: Quickshell.screens.find(screen => screen.name === targetScreenName) || null
    readonly property int physicalWidth: Math.round((selectedScreen?.width || 0) * (selectedScreen?.devicePixelRatio || 1))
    readonly property int physicalHeight: Math.round((selectedScreen?.height || 0) * (selectedScreen?.devicePixelRatio || 1))
    readonly property bool regionValid: !regionEnabled || selectedScreen && regionX >= 0 && regionY >= 0 && regionWidth > 0 && regionHeight > 0 && regionX + regionWidth <= physicalWidth && regionY + regionHeight <= physicalHeight
    readonly property bool regionSupported: selectedScreen && Math.abs((selectedScreen.devicePixelRatio || 1) - 1) < 0.001 && selectedScreen.orientation === selectedScreen.primaryOrientation
    readonly property bool busy: ["countdown", "working", "recording", "stopping"].includes(phase)
    readonly property bool oddVideoRegion: regionEnabled && (regionWidth % 2 !== 0 || regionHeight % 2 !== 0)

    function selectScreen(screenName) {
        if (busy)
            return screenName === targetScreenName;
        const screen = Quickshell.screens.find(candidate => candidate.name === screenName);
        if (!screen)
            return false;
        if (targetScreenName === screenName)
            return true;
        targetScreenName = screenName;
        regionX = 0;
        regionY = 0;
        regionWidth = Math.round(screen.width * screen.devicePixelRatio);
        regionHeight = Math.round(screen.height * screen.devicePixelRatio);
        regionEnabled = false;
        return true;
    }

    function setRegion(x, y, width, height) {
        if (busy || !selectedScreen || !regionSupported)
            return false;
        const values = [x, y, width, height].map(Number);
        if (values.some(value => !Number.isInteger(value)))
            return false;
        const [nextX, nextY, nextWidth, nextHeight] = values;
        if (nextX < 0 || nextY < 0 || nextWidth < 1 || nextHeight < 1 || nextX + nextWidth > physicalWidth || nextY + nextHeight > physicalHeight)
            return false;
        regionX = nextX;
        regionY = nextY;
        regionWidth = nextWidth;
        regionHeight = nextHeight;
        regionEnabled = true;
        return true;
    }

    function geometry(recorder) {
        if (!regionEnabled)
            return "";
        const width = recorder ? regionWidth + regionWidth % 2 : regionWidth;
        const height = recorder ? regionHeight + regionHeight % 2 : regionHeight;
        const localX = recorder ? Math.min(regionX, physicalWidth - width) : regionX;
        const localY = recorder ? Math.min(regionY, physicalHeight - height) : regionY;
        const x = Math.round(selectedScreen.x + localX);
        const y = Math.round(selectedScreen.y + localY);
        return x + "," + y + " " + width + "x" + height;
    }

    function capture(action) {
        if (busy || pickingRegion)
            return false;
        if (!selectedScreen || !regionValid || regionEnabled && !regionSupported || mode === "record" && oddVideoRegion && (regionWidth + regionWidth % 2 > physicalWidth || regionHeight + regionHeight % 2 > physicalHeight)) {
            error = "Choose a valid region on an available display";
            phase = "error";
            return false;
        }
        if (mode !== "screenshot" && mode !== "record")
            return false;
        error = "";
        resultPath = "";
        actionAfterSave = action === "draw" ? "draw" : "save";
        stopRequested = false;
        cancelRequested = false;
        const date = new Date();
        const stamp = date.getFullYear() + "-" + String(date.getMonth() + 1).padStart(2, "0") + "-" + String(date.getDate()).padStart(2, "0") + "_" + String(date.getHours()).padStart(2, "0") + "-" + String(date.getMinutes()).padStart(2, "0") + "-" + String(date.getSeconds()).padStart(2, "0") + "-" + String(date.getMilliseconds()).padStart(3, "0");
        const home = Quickshell.env("HOME") || "";
        const directory = destinationOverride || home + (mode === "record" ? "/Videos" : "/Pictures/Screenshots");
        activePath = directory.replace(/\/$/, "") + "/" + (mode === "record" ? "Recording_" + stamp + ".mp4" : "Screenshot_" + stamp + "." + (imageFormat === "jpeg" ? "jpg" : "png"));
        destinationOverride = "";
        phase = "countdown";
        hideRequested();
        launchTimer.interval = Math.max(Design.controlPageCollapseDelay + 120, delaySeconds * 1000);
        launchTimer.restart();
        return true;
    }

    function launch() {
        if (phase !== "countdown")
            return;
        if (!selectedScreen) {
            phase = "error";
            error = "Display disconnected before capture";
            return;
        }
        const area = geometry(mode === "record");
        if (mode === "screenshot") {
            const args = ["grim", "-t", imageFormat === "jpeg" ? "jpeg" : "png"];
            if (!area)
                args.push("-o", targetScreenName);
            if (imageFormat === "jpeg")
                args.push("-q", String(Math.max(1, Math.min(100, jpegQuality))));
            if (includePointer)
                args.push("-c");
            if (area)
                args.push("-g", area);
            args.push(activePath);
            screenshotProcess.command = args;
            phase = "working";
            screenshotProcess.running = true;
        } else {
            const args = ["wf-recorder", "-o", targetScreenName, "-f", activePath, "-r", String(frameRate === 30 ? 30 : 60)];
            if (oddVideoRegion) {
                const captureX = Math.min(regionX, physicalWidth - regionWidth - regionWidth % 2);
                const captureY = Math.min(regionY, physicalHeight - regionHeight - regionHeight % 2);
                args.push("-F", "format=bgr0,crop=" + regionWidth + ":" + regionHeight + ":" + (regionX - captureX) + ":" + (regionY - captureY), "-c", "libx264rgb", "-x", "bgr0");
            }
            if (includeAudio)
                args.push("-a");
            if (area)
                args.push("-g", area);
            recorderProcess.command = args;
            phase = "working";
            recorderProcess.running = true;
        }
    }

    function stop() {
        if (phase === "countdown") {
            launchTimer.stop();
            phase = "idle";
            return true;
        }
        if (!recorderProcess.running)
            return false;
        stopRequested = true;
        phase = "stopping";
        recorderProcess.signal(2);
        stopGuard.restart();
        return true;
    }

    function cancel() {
        if (phase === "countdown") {
            launchTimer.stop();
            phase = "idle";
            return true;
        }
        if (!recorderProcess.running)
            return false;
        cancelRequested = true;
        return stop();
    }

    function snapshot() {
        return {
            targetScreenName: targetScreenName,
            mode: mode,
            regionEnabled: regionEnabled,
            region: {
                x: regionX,
                y: regionY,
                width: regionWidth,
                height: regionHeight
            },
            physicalWidth: physicalWidth,
            physicalHeight: physicalHeight,
            regionSupported: regionSupported,
            regionValid: regionValid,
            imageFormat: imageFormat,
            frameRate: frameRate,
            includeAudio: includeAudio,
            includePointer: includePointer,
            phase: phase,
            pickingRegion: pickingRegion,
            selectionReady: selectionReady,
            error: error,
            resultPath: resultPath
        };
    }

    function openResult() {
        if (phase !== "done" || !resultPath)
            return false;
        Quickshell.execDetached({
            command: ["xdg-open", resultPath]
        });
        return true;
    }

    function beginPick() {
        if (busy || !selectedScreen || !regionSupported)
            return false;
        selectionReady = regionEnabled;
        hideRequested();
        pickDelay.restart();
        return true;
    }

    function finishPick(x, y, width, height) {
        if (!pickingRegion)
            return false;
        const accepted = setRegion(x, y, width, height);
        if (accepted)
            selectionReady = true;
        return accepted;
    }

    function adjustPick() {
        if (!pickingRegion || !selectionReady)
            return false;
        pickingRegion = false;
        selectionReady = false;
        regionPicked(targetScreenName);
        return true;
    }

    function commitPick(action) {
        if (!pickingRegion || !selectionReady)
            return false;
        if (action === "saveTo") {
            destinationRequested();
            return true;
        }
        if (action !== "save" && action !== "draw")
            return false;
        pickingRegion = false;
        selectionReady = false;
        return capture(action);
    }

    function commitPickTo(directory) {
        const path = String(directory || "").trim();
        if (!pickingRegion || !selectionReady || !path.startsWith("/") || path.indexOf("\u0000") >= 0)
            return false;
        destinationOverride = path;
        return commitPick("save");
    }

    function cancelPick() {
        if (!pickingRegion && !pickDelay.running)
            return false;
        pickDelay.stop();
        pickingRegion = false;
        selectionReady = false;
        regionPicked(targetScreenName);
        return true;
    }

    Timer {
        id: launchTimer
        onTriggered: root.launch()
    }

    Timer {
        id: pickDelay
        interval: Design.controlPageCollapseDelay + 120
        onTriggered: root.pickingRegion = true
    }

    Timer {
        id: stopGuard
        interval: 5000
        onTriggered: {
            if (recorderProcess.running)
                recorderProcess.signal(9);
        }
    }

    Process {
        id: screenshotProcess
        stderr: StdioCollector {
            onStreamFinished: if (text.trim())
                root.error = text.trim()
        }
        onExited: exitCode => {
            if (root.phase !== "working")
                return;
            if (exitCode === 0) {
                root.resultPath = root.activePath;
                root.phase = "done";
                if (root.actionAfterSave === "draw")
                    Quickshell.execDetached({
                        command: ["satty", "--filename", root.activePath, "--output-filename", root.activePath, "--initial-tool", "brush"]
                    });
            } else {
                root.phase = "error";
                root.error = root.error || "Screenshot failed";
            }
        }
    }

    Process {
        id: recorderProcess
        property string failureOutput: ""
        stderr: StdioCollector {
            onStreamFinished: recorderProcess.failureOutput = text.trim()
        }
        onStarted: root.phase = "recording"
        onExited: exitCode => {
            stopGuard.stop();
            if (root.cancelRequested) {
                cleanupProcess.command = ["rm", "--", root.activePath];
                cleanupProcess.running = true;
                return;
            }
            if (root.stopRequested && exitCode === 0) {
                root.resultPath = root.activePath;
                root.phase = "done";
            } else {
                root.phase = "error";
                root.error = recorderProcess.failureOutput || "Recording failed or stopped unexpectedly";
            }
        }
    }

    Process {
        id: cleanupProcess
        onExited: exitCode => {
            root.resultPath = "";
            root.phase = exitCode === 0 ? "idle" : "error";
            root.error = exitCode === 0 ? "" : "Could not remove the cancelled recording";
        }
    }
}
