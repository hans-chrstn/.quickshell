import QtQuick
import QtTest
import "../../services/screenpicker/ShareSessionModel.js" as ShareSessionModel

TestCase {
    name: "ShareSessionModel"

    function test_tracksOnlyNewShare() {
        const tracked = ShareSessionModel.newPaths(["existing"], ["existing", "new-share"]);
        compare(tracked.length, 1);
        compare(tracked[0], "new-share");
        verify(ShareSessionModel.tracksActivePath(tracked, ["existing", "new-share"]));
        verify(!ShareSessionModel.tracksActivePath(tracked, ["existing"]));
    }
}
