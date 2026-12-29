import QtQuick
import QtTest
import "../../services/contexts/WorkspaceContextModel.js" as ContextModel

TestCase {
    name: "WorkspaceContextModel"

    function test_captureNormalizesAndBounds() {
        const result = ContextModel.create("Writing", [
            {
                appId: "org.example.Editor",
                title: "Draft",
                screenName: "DP-1",
                workspaceId: 3,
                preview: {
                    x: 0.1,
                    y: 0.2,
                    width: 0.6,
                    height: 0.7
                }
            }
        ], {
            "DP-1": "/wallpapers/draft.png"
        }, true, []);
        compare(result.context.id, "context-writing");
        compare(result.context.placements.length, 1);
        compare(result.context.wallpapers["DP-1"], "/wallpapers/draft.png");
        compare(result.context.doNotDisturb, true);
        compare(ContextModel.normalizedContexts([result.context, result.context]).length, 1);
    }

    function test_planOnlyMovesExactAvailableWindow() {
        const saved = ContextModel.create("Writing", [
            {
                appId: "org.example.Editor",
                title: "Draft",
                screenName: "DP-1",
                workspaceId: 3
            }
        ], {}, null, []).context;
        const planned = ContextModel.plan(saved, [
            {
                address: "0xabc",
                appId: "org.example.Editor",
                title: "Draft",
                screenName: "DP-1",
                workspaceId: 2
            }
        ], ["DP-1"], []);
        compare(planned.changes.length, 1);
        compare(planned.changes[0].workspaceId, 3);
        compare(planned.missing.length, 0);
        compare(ContextModel.plan(saved, [], ["DP-1"], []).missing.length, 1);
        compare(ContextModel.plan(saved, [
            {
                address: "0xabc",
                appId: "org.example.Editor",
                title: "Draft",
                screenName: "HDMI-A-1",
                workspaceId: 2
            }
        ], ["DP-1"], []).changes.length, 0);
    }

    function test_moveCommandValidatesIdentity() {
        compare(ContextModel.moveCommand("bad", 3, true), "");
        compare(ContextModel.moveCommand("0xabc", 3, false), "movetoworkspacesilent 3,address:0xabc");
        verify(ContextModel.moveCommand("0xabc", 3, true).includes("follow = false"));
    }
}
