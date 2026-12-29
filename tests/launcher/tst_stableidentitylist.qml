import QtQuick
import QtTest
import "../../services/launcher/StableIdentityList.js" as StableIdentityList

TestCase {
    name: "StableIdentityList"

    function test_changingLabelsKeepRowsAndOrder() {
        const first = [
            {
                id: "window:1",
                title: "Loading"
            },
            {
                id: "app:2",
                title: "App"
            }
        ];
        const initial = StableIdentityList.stabilize("test.results", "r", first);
        const changed = StableIdentityList.stabilize("test.results", "r", [
            {
                id: "app:2",
                title: "App"
            },
            {
                id: "window:1",
                title: "Loaded"
            }
        ]);
        verify(changed === initial);
        compare(changed[0].id, "window:1");
        const newQuery = StableIdentityList.stabilize("test.results", "t", first.slice());
        verify(newQuery !== initial);
        const newIdentity = StableIdentityList.stabilize("test.results", "t", [
            {
                id: "window:3",
                title: "New"
            }
        ]);
        compare(newIdentity.length, 1);
        StableIdentityList.clear("test.results");
    }
}
