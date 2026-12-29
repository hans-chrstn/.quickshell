import QtQuick
import QtTest
import "../../services/windows/WindowModel.js" as WindowModel
import "../../services/launcher/LauncherIndex.js" as LauncherIndex

TestCase {
    name: "WindowModel"

    function fixture(address, title, appId, screenName, workspaceName) {
        return {
            address: address.slice(2),
            title: title,
            monitor: {
                name: screenName
            },
            workspace: {
                id: 3,
                name: workspaceName
            },
            lastIpcObject: {
                address: address,
                class: appId,
                pid: 4312,
                at: [100, 80],
                size: [500, 300],
                mapped: true
            }
        };
    }

    function test_normalizeFiltersStaleAndDuplicateWindows() {
        const first = fixture("0xabc", "Editor", "code", "DP-1", "3");
        const hidden = fixture("0xdef", "Hidden", "hidden", "DP-1", "3");
        hidden.lastIpcObject.hidden = true;
        const result = WindowModel.normalize([first, first, hidden, fixture("0xinvalid", "Invalid", "x", "DP-1", "3")]);
        compare(result.length, 1);
        compare(result[0].id, "window:0xabc");
        compare(result[0].screenName, "DP-1");
        compare(result[0].pid, 4312);
        compare(WindowModel.canonicalAddress("ABC"), "0xabc");
    }

    function test_searchPreservesDistinctWindowsWithSameTitle() {
        const windows = WindowModel.normalize([fixture("0xabc", "Editor", "code", "DP-1", "3"), fixture("0xdef", "Editor", "code", "DP-3", "4")]);
        const result = WindowModel.search(windows, "editor", LauncherIndex.fuzzyScore, 12);
        compare(result.length, 2);
        verify(result[0].address !== result[1].address);
        compare(WindowModel.search(windows, "", LauncherIndex.fuzzyScore, 12).length, 0);
    }

    function test_cueClipsToTargetScreen() {
        const target = WindowModel.normalize([fixture("0xabc", "Editor", "code", "DP-1", "3")])[0];
        compare(WindowModel.cueRectangle(target, {
            name: "DP-3",
            x: 0,
            y: 0,
            width: 1920,
            height: 1080
        }), null);
        const clipped = WindowModel.cueRectangle(target, {
            name: "DP-1",
            x: 200,
            y: 0,
            width: 400,
            height: 200
        });
        compare(clipped.x, 0);
        compare(clipped.width, 400);
        compare(clipped.height, 120);
    }

    function test_focusCommandsAcceptOnlyCanonicalAddresses() {
        compare(WindowModel.focusCommand("ABC", true), 'hl.dsp.focus({ window = "address:0xabc" })');
        compare(WindowModel.focusCommand("0xabc", false), "focuswindow address:0xabc");
        compare(WindowModel.focusCommand('0xabc" })', true), "");
        compare(WindowModel.focusCommand("0x0", true), "");
    }
}
