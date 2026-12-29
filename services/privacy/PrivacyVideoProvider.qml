import QtQuick
import Quickshell.Services.Pipewire
import "PrivacyVideoModel.js" as PrivacyVideoModel

QtObject {
    id: root

    property var nodes: []
    property var state: PrivacyVideoModel.snapshot([])

    function synchronize() {
        const values = Pipewire.linkGroups?.values || [];
        const seen = new Set();
        const candidates = [];
        for (const group of values) {
            for (const node of [group?.source, group?.target]) {
                if (!node || seen.has(node.id))
                    continue;
                seen.add(node.id);
                candidates.push(node);
            }
        }
        nodes = candidates;
        publishTimer.restart();
    }

    function publish() {
        state = PrivacyVideoModel.snapshot(Pipewire.linkGroups?.values || []);
    }

    Component.onCompleted: synchronize()

    property Connections linksChanged: Connections {
        target: Pipewire.linkGroups
        function onValuesChanged() {
            root.synchronize();
        }
    }

    property PwObjectTracker tracker: PwObjectTracker {
        objects: root.nodes
    }

    property Timer publishTimer: Timer {
        interval: 60
        onTriggered: root.publish()
    }
}
