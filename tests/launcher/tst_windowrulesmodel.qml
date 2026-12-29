import QtQuick
import QtTest
import "../../services/windows/WindowRulesModel.js" as RulesModel

TestCase {
    name: "WindowRulesModel"

    function test_validationAndPreview() {
        compare(RulesModel.normalizedRule({
            appId: "bad/exec",
            floating: true
        }), null);
        compare(RulesModel.normalizedRule({
            appId: "org.example.App"
        }), null);
        const rule = RulesModel.normalizedRule({
            appId: "org.example.App",
            floating: true,
            width: 900,
            height: 600
        });
        compare(rule.width, 900);
        compare(RulesModel.matchingWindows(rule, [
            {
                appId: "org.example.App"
            },
            {
                appId: "org.example.App2"
            }
        ]).length, 1);
        compare(RulesModel.normalizedRules([rule, rule]).length, 1);
    }

    function test_reversibleLuaProgram() {
        const code = RulesModel.luaProgram([
            {
                appId: "org.example.App",
                floating: true,
                workspaceId: 3,
                screenName: "DP-1"
            }
        ], 123);
        verify(code.includes('class="^org%.example%.App$"'));
        verify(code.includes("workspace=3"));
        verify(code.includes('monitor="DP-1"'));
        verify(code.includes("rule:set_enabled(false)"));
        verify(code.includes("inspire-window-123-0"));
        verify(!code.includes("bad/exec"));
    }
}
