import QtQuick
import QtTest
import "../../services/session/PowerActionModel.js" as PowerActionModel

TestCase {
    name: "PowerActionModel"

    function test_actionsStayOrderedAndDistinct() {
        const actions = PowerActionModel.allActions();
        compare(actions.map(action => action.id).join(","), "suspend,logout,restart,poweroff");
        compare(new Set(actions.map(action => action.id)).size, actions.length);
    }

    function test_selectionCanBeCancelledWithoutExecution() {
        compare(PowerActionModel.select("", "restart"), "restart");
        compare(PowerActionModel.select("restart", "restart"), "");
        compare(PowerActionModel.select("restart", "logout"), "logout");
        compare(PowerActionModel.select("restart", "unknown"), "restart");
    }

    function test_confirmationNamesTheConsequence() {
        compare(PowerActionModel.confirmation("logout"), "Log out of this session?");
        compare(PowerActionModel.confirmation("suspend"), "Put this computer to sleep?");
        compare(PowerActionModel.confirmation("restart"), "Restart this computer?");
        compare(PowerActionModel.confirmation("poweroff"), "Shut down this computer?");
        compare(PowerActionModel.confirmation(""), "");
    }
}
