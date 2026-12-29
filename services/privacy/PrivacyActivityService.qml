pragma Singleton

import QtQuick
import Quickshell
import qs.services
import qs.services.audio
import qs.services.capture
import qs.services.config
import qs.services.session
import qs.services.windows
import "PrivacyWindowModel.js" as PrivacyWindowModel

Singleton {
    id: root

    property bool dismissed: false
    property string targetScreenName: ""
    readonly property bool microphoneActive: AudioService.privacy.microphoneActive === true
    readonly property bool recordingActive: CaptureService.phase === "recording" || CaptureService.phase === "stopping"
    readonly property bool systemAudioCaptureActive: AudioService.privacy.monitorCaptureActive === true
    readonly property bool cameraActive: videoProvider.state.cameraActive === true
    readonly property bool screenShareActive: videoProvider.state.screenShareActive === true || videoProvider.state.videoActive === true
    readonly property var sharePathKeys: (videoProvider.state.paths || []).filter(path => path.kind === "screen").map(path => path.key)
    readonly property var microphoneClients: AudioPrivacyPresentationService.presentation
    readonly property bool active: microphoneActive || recordingActive || systemAudioCaptureActive || cameraActive || screenShareActive
    readonly property string awarenessKey: {
        const microphoneKeys = new Set((AudioService.privacy.paths || []).filter(path => path.microphone === true).map(path => String(path.clientKey || "")));
        const clients = Array.from(microphoneKeys).sort().join("|");
        const video = (videoProvider.state.paths || []).map(path => path.key + ":" + path.kind).join("|");
        return (microphoneActive ? "mic:" + clients : "") + (recordingActive ? ":recording" : "") + (systemAudioCaptureActive ? ":monitor" : "") + (video ? ":video:" + video : "");
    }
    readonly property bool visibleActivity: ConfigService.privacyIndicatorEnabled && active && !dismissed
    readonly property var windowMarkers: LockController.locked ? [] : PrivacyWindowModel.attributed(AudioService.privacy, videoProvider.state, WindowService.windows)
    readonly property var sourceDetails: {
        const details = [];
        const microphoneKeys = new Set((AudioService.privacy.paths || []).filter(path => path.microphone === true).map(path => path.clientKey));
        for (const client of AudioService.privacy.clients || []) {
            if (microphoneKeys.has(client.key))
                details.push((client.displayName || "Unknown app") + " · microphone");
        }
        for (const path of videoProvider.state.paths || [])
            details.push((path.application || "Unknown app") + " · " + (path.kind === "camera" ? "camera" : path.kind === "screen" ? "screen" : "video"));
        if (recordingActive)
            details.push("Screen recording");
        if (systemAudioCaptureActive)
            details.push("System audio capture");
        return Array.from(new Set(details)).slice(0, 6);
    }

    function synchronizeTarget() {
        if (!active) {
            targetScreenName = "";
            return;
        }
        targetScreenName = ScreenService.resolve(recordingActive ? CaptureService.targetScreenName : targetScreenName);
    }

    function dismiss() {
        dismissed = true;
    }

    function moveToScreen(screenName) {
        const name = String(screenName || "");
        if (!active || ScreenService.resolve(name) !== name)
            return false;
        targetScreenName = name;
        return true;
    }

    onAwarenessKeyChanged: dismissed = false
    onActiveChanged: {
        synchronizeTarget();
        WindowService.setPrivacyConsumer(active && !LockController.locked);
    }
    onRecordingActiveChanged: synchronizeTarget()
    Component.onCompleted: WindowService.setPrivacyConsumer(active && !LockController.locked)

    Connections {
        target: Quickshell
        function onScreensChanged() {
            root.synchronizeTarget();
        }
    }

    Connections {
        target: LockController
        function onLockedChanged() {
            WindowService.setPrivacyConsumer(root.active && !LockController.locked);
        }
    }

    property PrivacyVideoProvider videoProvider: PrivacyVideoProvider {}
}
