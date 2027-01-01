import QtQuick
import QtTest
import "../../services/windows/AppChoiceModel.js" as AppChoiceModel

TestCase {
    name: "AppChoiceModel"

    function test_runningAppsUseObservedIdentityAndBoundChoices() {
        const windows = [
            {
                appId: "Glide",
                title: "First tab"
            },
            {
                appId: "glide",
                title: "Second tab"
            },
            {
                appId: "rio",
                title: "rio"
            },
            {
                appId: "",
                title: "Unknown"
            }
        ];
        const choices = AppChoiceModel.runningApps(windows, 1);
        compare(choices.length, 1);
        compare(choices[0].id, "Glide");
        compare(choices[0].subtitle, "First tab");
        compare(windows.length, 4);
        compare(AppChoiceModel.runningApps(windows).length, 2);
        const refreshed = AppChoiceModel.runningApps([
            {
                appId: "Glide",
                title: "Another tab"
            },
            {
                appId: "rio",
                title: "Changing title"
            }
        ]);
        verify(refreshed === AppChoiceModel.runningApps(windows));
    }

    function test_unidentifiedWindowCanBeSelectedOnlyByExplicitConsumers() {
        const windows = [
            {
                appId: "",
                title: "Vulkan test",
                pid: 3105
            }
        ];
        compare(AppChoiceModel.runningApps(windows).length, 0);
        const choices = AppChoiceModel.runningApps(windows, 24, true);
        compare(choices.length, 1);
        compare(choices[0].id, "pid:3105");
        compare(choices[0].name, "Vulkan test");
        compare(choices[0].subtitle, "PID 3105");
    }
}
