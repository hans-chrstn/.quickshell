import QtQuick
import Quickshell
import Quickshell.Io
import qs.panels
import qs.services.controlcenter
import qs.services.session

ShellRoot {
    Component.onCompleted: ControlCenterService.openPinnedItem("power", "DP-1")

    IpcHandler {
        target: "power-review"

        function select(actionId: string): bool {
            return PowerService.select(actionId);
        }

        function cancel(): void {
            PowerService.cancel();
        }

        function status(): string {
            return JSON.stringify({
                opened: ControlCenterService.opened,
                currentItem: ControlCenterService.currentItem,
                pendingActionId: PowerService.pendingActionId
            });
        }
    }

    RightRailWindow {
        screen: Quickshell.screens.find(screen => screen.name === "DP-1")
        focusGrabEnabled: false
    }
}
