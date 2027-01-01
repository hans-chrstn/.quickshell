pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import "PowerActionModel.js" as PowerActionModel

Singleton {
    id: root

    readonly property var actions: PowerActionModel.allActions()
    property string pendingActionId: ""
    readonly property string pendingTitle: PowerActionModel.action(pendingActionId)?.title || ""
    readonly property string confirmationText: PowerActionModel.confirmation(pendingActionId)

    function select(actionId) {
        pendingActionId = PowerActionModel.select(pendingActionId, actionId);
        return pendingActionId === actionId;
    }

    function cancel() {
        pendingActionId = "";
    }

    function confirm() {
        const action = PowerActionModel.action(pendingActionId);
        if (!action)
            return false;
        pendingActionId = "";
        execution.actionId = action.id;
        execution.restart();
        return true;
    }

    Timer {
        id: execution
        property string actionId: ""
        interval: 180
        onTriggered: {
            const selected = actionId;
            actionId = "";
            if (selected === "logout")
                Hyprland.dispatch(Hyprland.usingLua ? "hl.dsp.exit()" : "exit");
            else if (selected === "suspend")
                Quickshell.execDetached(["systemctl", "suspend"]);
            else if (selected === "restart")
                Quickshell.execDetached(["systemctl", "reboot"]);
            else if (selected === "poweroff")
                Quickshell.execDetached(["systemctl", "poweroff"]);
        }
    }
}
