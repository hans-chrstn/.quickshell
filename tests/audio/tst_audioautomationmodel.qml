import QtQuick
import QtTest
import "../../services/audio/AudioAutomationModel.js" as AutomationModel

TestCase {
    name: "AudioAutomationModel"

    readonly property var scenes: [
        {
            id: "work",
            name: "Work"
        }
    ]

    function rule(conditions, logic = "all") {
        return {
            id: "audio-rule-work",
            name: "Work",
            enabled: true,
            logic: logic,
            conditions: conditions,
            action: "suggest",
            sceneId: "work"
        };
    }

    function test_normalizationRejectsIncompleteAndUnknownScenes() {
        compare(AutomationModel.normalizedRule(rule([
            {
                kind: "app",
                value: "glide"
            },
            {
                kind: "title",
                value: ""
            }
        ]), scenes), null);
        compare(AutomationModel.normalizedRule(rule([
            {
                kind: "app",
                value: "glide"
            }
        ]), []), null);
        compare(AutomationModel.normalizedRule(rule([
            {
                kind: "app",
                value: "glide;rm"
            }
        ]), scenes), null);
        const saved = AutomationModel.normalizedRule(rule([
            {
                kind: "app",
                value: "Glide"
            }
        ]), scenes);
        compare(saved.conditions[0].value, "glide");
        compare(saved.action, "suggest");
    }

    function test_allWindowConditionsUseOneWindow() {
        const saved = AutomationModel.normalizedRule(rule([
            {
                kind: "app",
                value: "glide"
            },
            {
                kind: "title",
                value: "Music"
            }
        ]), scenes);
        verify(!AutomationModel.matches(saved, [
            {
                appId: "glide",
                title: "Mail"
            },
            {
                appId: "rio",
                title: "Music"
            }
        ], []));
        verify(AutomationModel.matches(saved, [
            {
                appId: "Glide",
                title: "Music — Glide"
            }
        ], []));
    }

    function test_anyAndDeviceAvailability() {
        const saved = AutomationModel.normalizedRule(rule([
            {
                kind: "app",
                value: "glide"
            },
            {
                kind: "device",
                value: "output-device:usb"
            }
        ], "any"), scenes);
        verify(AutomationModel.matches(saved, [], [
            {
                stableKey: "output-device:usb",
                ready: true
            }
        ]));
        verify(!AutomationModel.matches(saved, [], [
            {
                stableKey: "output-device:usb",
                ready: false
            }
        ]));
        const strict = AutomationModel.normalizedRule(rule(saved.conditions, "all"), scenes);
        verify(!AutomationModel.matches(strict, [
            {
                appId: "glide",
                title: "Home"
            }
        ], []));
        verify(AutomationModel.matches(strict, [
            {
                appId: "glide",
                title: "Home"
            }
        ], [
            {
                stableKey: "output-device:usb",
                ready: true
            }
        ]));
        verify(AutomationModel.requiresWindows([strict]));
        verify(AutomationModel.requiresDevices([strict]));
    }

    function test_notExcludesPresentWindowOrDevice() {
        const saved = AutomationModel.normalizedRule(rule([
            {
                kind: "app",
                value: "glide"
            },
            {
                kind: "title",
                value: "Meeting",
                not: true
            },
            {
                kind: "device",
                value: "output-device:usb",
                not: true
            }
        ]), scenes);
        verify(AutomationModel.matches(saved, [
            {
                appId: "glide",
                title: "Music"
            }
        ], []));
        verify(!AutomationModel.matches(saved, [
            {
                appId: "glide",
                title: "Music"
            },
            {
                appId: "rio",
                title: "Meeting"
            }
        ], []));
        verify(!AutomationModel.matches(saved, [
            {
                appId: "glide",
                title: "Music"
            }
        ], [
            {
                stableKey: "output-device:usb",
                ready: true
            }
        ]));
        const absent = AutomationModel.normalizedRule(rule([
            {
                kind: "app",
                value: "glide",
                not: true
            }
        ]), scenes);
        verify(AutomationModel.matches(absent, [], []));
    }

    function test_boundsAndDisabledDemand() {
        const values = Array.from({
            length: 30
        }, (_, index) => Object.assign(rule([
                {
                    kind: "title",
                    value: "Music"
                }
            ]), {
                id: "audio-rule-" + index
            }));
        compare(AutomationModel.normalizedRules(values, scenes).length, 16);
        const disabled = AutomationModel.normalizedRule(Object.assign(rule([
            {
                kind: "app",
                value: "glide"
            }
        ]), {
            enabled: false
        }), scenes);
        verify(!AutomationModel.requiresWindows([disabled]));
        compare(AutomationModel.normalizedRule(rule(Array.from({
            length: 5
        }, () => ({
                    kind: "app",
                    value: "glide"
                }))), scenes), null);
    }

    function test_transitionAndCooldown() {
        const saved = AutomationModel.normalizedRule(rule([
            {
                kind: "app",
                value: "glide"
            }
        ]), scenes);
        const active = {
            [saved.id]: true
        };
        const inactive = {
            [saved.id]: false
        };
        compare(AutomationModel.firstRisingRule([saved], active, active, {}, 200000), null);
        compare(AutomationModel.firstRisingRule([saved], inactive, active, {
            [saved.id]: 150000
        }, 200000), null);
        compare(AutomationModel.firstRisingRule([saved], inactive, active, {
            [saved.id]: 1
        }, 200000).id, saved.id);
    }
}
