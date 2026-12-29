import QtQuick
import QtTest
import "../../services/audio/AudioSceneRules.js" as Rules

TestCase {
    name: "AudioSceneRules"

    function test_onlyKnownScenesAndPhysicalDevicesAreKept() {
        const scenes = [
            {
                id: "studio"
            }
        ];
        const rules = Rules.normalized([
            {
                sceneId: "studio",
                deviceKey: "output-device:scarlett"
            },
            {
                sceneId: "old",
                deviceKey: "input-device:mic"
            },
            {
                sceneId: "studio",
                deviceKey: "output-device:scarlett"
            },
            {
                sceneId: "studio",
                deviceKey: "playback-stream:browser"
            }
        ], scenes);
        compare(rules.length, 1);
        compare(rules[0].deviceKey, "output-device:scarlett");
    }

    function test_connectOnlyTriggersForNewReadyDevice() {
        const before = ["output-device:speakers"];
        const update = Rules.newlyAvailable(before, [
            {
                stableKey: "output-device:speakers",
                ready: true
            },
            {
                stableKey: "input-device:scarlett",
                ready: true
            },
            {
                stableKey: "output-device:offline",
                ready: false
            }
        ]);
        compare(update.added.length, 1);
        compare(update.added[0], "input-device:scarlett");
        compare(Rules.matchingRule([
            {
                sceneId: "studio",
                deviceKey: "input-device:scarlett"
            }
        ], update.added).sceneId, "studio");
    }
}
