import QtQuick
import Quickshell
import FrameMetrics

Item {
    id: root

    property int targetPid: 0
    property bool observing: false
    property bool available: false
    property real fps: 0
    property real presentIntervalMs: 0
    property real longestPresentIntervalMs: 0
    property string error: ""

    function syncMetrics() {
        available = observer.available === true;
        fps = Number(observer.fps) || 0;
        presentIntervalMs = Number(observer.presentIntervalMs) || 0;
        longestPresentIntervalMs = Number(observer.longestPresentIntervalMs) || 0;
    }

    function syncError() {
        error = String(observer.error || "");
    }

    Component.onCompleted: {
        syncMetrics();
        syncError();
    }

    function matchesLaunch(pid, token) {
        return trackerLoader.item?.matches(pid, token) || false;
    }

    signal metricsChanged

    FrameMetricsObserver {
        id: observer
        targetPid: root.targetPid
        enabled: root.observing
        onMetricsChanged: {
            root.syncMetrics();
            root.metricsChanged();
        }
        onErrorChanged: root.syncError()
    }

    Loader {
        id: trackerLoader
        active: Quickshell.env("QS_FRAME_METRICS_TRACKER_AVAILABLE") === "1"
        source: Qt.resolvedUrl("FrameLaunchSource.qml")
    }
}
