import QtQuick
import QtTest
import "../../services/privacy/PrivacyVideoModel.js" as PrivacyVideoModel

TestCase {
    name: "PrivacyVideoModel"

    function link(sourceId, sourceName, sourceProperties, targetId) {
        return {
            source: {
                id: sourceId,
                name: sourceName,
                properties: Object.assign({
                    "media.class": "Video/Source"
                }, sourceProperties)
            },
            target: {
                id: targetId,
                name: "Viewer",
                properties: {
                    "media.class": "Stream/Input/Video",
                    "application.name": "Viewer"
                }
            }
        };
    }

    function test_activeLinkedVideoClassification() {
        const state = PrivacyVideoModel.snapshot([link(7, "USB Camera", {
                "device.api": "v4l2"
            }, 11), link(8, "xdg-desktop-portal-hyprland", {}, 12)]);
        verify(state.cameraActive);
        verify(state.screenShareActive);
        compare(state.paths.length, 2);
    }

    function test_unknownVideoIsReportedWithoutAssumingCamera() {
        const state = PrivacyVideoModel.snapshot([link(7, "Virtual video source", {}, 11)]);
        verify(state.videoActive);
        verify(!state.cameraActive);
        verify(!state.screenShareActive);
    }

    function test_unlinkedAndNonVideoPathsAreIgnored() {
        const state = PrivacyVideoModel.snapshot([
            {
                source: {
                    id: 3,
                    properties: {
                        "media.class": "Audio/Source"
                    }
                },
                target: {
                    id: 4,
                    properties: {
                        "media.class": "Stream/Input/Video"
                    }
                }
            },
            {
                source: {
                    id: 5,
                    properties: {
                        "media.class": "Video/Source"
                    }
                },
                target: {
                    id: 6,
                    properties: {
                        "media.class": "Audio/Sink"
                    }
                }
            }
        ]);
        compare(state.paths.length, 0);
    }
}
