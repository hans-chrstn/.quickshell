//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma StateDir $BASE/quickshell-greeter

import QtQuick
import Quickshell
import Quickshell.Io
import qs.panels
import qs.services.session

ShellRoot {
    readonly property var greeter: GreeterService

    IpcHandler {
        target: "quickshell-greeter"

        function status(): string {
            return JSON.stringify(GreeterService.snapshot());
        }

        function selectSession(id: string): bool {
            return GreeterService.chooseSession(id);
        }

        function setCustomCommand(command: string): bool {
            return GreeterService.setCustomCommand(command);
        }

        function previewState(state: string): bool {
            return GreeterService.previewState(state);
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: GreeterWindow {
            required property var modelData
            screen: modelData
        }
    }
}
