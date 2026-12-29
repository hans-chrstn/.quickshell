import QtQuick
import QtTest
import "../../services/privacy/PrivacyWindowModel.js" as PrivacyWindowModel

TestCase {
    name: "PrivacyWindowModel"

    function test_exactMicWindowOnly() {
        const state = {
            clients: [
                {
                    key: "browser",
                    applicationKey: "org.example.Browser"
                }
            ],
            paths: [
                {
                    clientKey: "browser",
                    microphone: true
                }
            ]
        };
        const windows = [
            {
                address: "0x1",
                appId: "org.example.Browser",
                screenName: "DP-1",
                workspaceId: 2,
                geometry: {
                    x: 40,
                    y: 80,
                    width: 300,
                    height: 200
                }
            }
        ];
        compare(PrivacyWindowModel.attributed(state, {}, windows).length, 1);
        compare(PrivacyWindowModel.attributed(state, {}, windows.concat(Object.assign({}, windows[0], {
            address: "0x2"
        }))).length, 0);
    }

    function test_screenShareIsGlobalOnly() {
        const video = {
            paths: [
                {
                    kind: "screen",
                    application: "org.example.Browser"
                }
            ]
        };
        compare(PrivacyWindowModel.attributed({}, video, [
            {
                appId: "org.example.Browser",
                address: "0x1",
                screenName: "DP-1",
                workspaceId: 1,
                geometry: {
                    x: 0,
                    y: 0,
                    width: 100,
                    height: 100
                }
            }
        ]).length, 0);
    }

    function test_markerStaysOnCurrentWorkspaceAndLiveWindow() {
        const window = {
            address: "0x1",
            appId: "org.example.Browser",
            screenName: "DP-1",
            workspaceId: 2,
            geometry: {
                x: 10,
                y: 10,
                width: 100,
                height: 100
            }
        };
        const marker = Object.assign({}, window, {
            kind: "microphone"
        });
        compare(PrivacyWindowModel.visibleOnScreen([marker], "DP-1", 2, [window]).length, 1);
        compare(PrivacyWindowModel.visibleOnScreen([marker], "DP-1", 3, [window]).length, 0);
        compare(PrivacyWindowModel.visibleOnScreen([marker], "DP-3", 2, [window]).length, 0);
        compare(PrivacyWindowModel.visibleOnScreen([marker], "DP-1", 2, []).length, 0);
    }
}
