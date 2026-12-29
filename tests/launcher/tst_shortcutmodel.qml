import QtQuick
import QtTest
import "../../services/shortcuts/ShortcutModel.js" as ShortcutModel

TestCase {
    name: "ShortcutModel"

    function test_liveBindsAndConflicts() {
        const binds = ShortcutModel.normalizeBinds([
            {
                key: "P",
                modmask: 8,
                dispatcher: "HL.Dispatcher(exec_cmd)"
            },
            {
                key: "P",
                modmask: 8,
                dispatcher: "HL.Dispatcher(close)"
            },
            {
                key: "P",
                modmask: 8,
                submap: "move",
                dispatcher: "HL.Dispatcher(move)"
            }
        ]);
        compare(binds.length, 3);
        compare(binds[0].sequence, "Alt + P");
        verify(binds[0].conflict);
        verify(binds[1].conflict);
        verify(!binds[2].conflict);
        compare(binds[2].submap, "move");
    }

    function test_globalActionsDoNotInventKeys() {
        const actions = ShortcutModel.normalizeGlobals([
            {
                name: "new-shell:launcher",
                description: "Open the application launcher"
            }
        ]);
        compare(actions.length, 1);
        compare(actions[0].sequence, "");
        compare(actions[0].title, "Open the application launcher");
    }
}
