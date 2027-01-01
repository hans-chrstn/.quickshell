import QtQuick
import FrameMetrics

Item {
    function matches(pid, token) {
        return tracker.matches(pid, token);
    }

    FrameLaunchTracker {
        id: tracker
    }
}
