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
            return JSON.stringify({
                available: GreeterService.available,
                activeScreenName: GreeterService.activeScreenName,
                selectedSessionId: GreeterService.selectedSessionId,
                sessions: GreeterService.sessions.map(item => ({
                            id: item.id,
                            name: item.name
                        })),
                checking: GreeterService.checking,
                requiresResponse: GreeterService.requiresResponse,
                failed: GreeterService.failed,
                message: GreeterService.message
            });
        }

        function selectSession(id: string): bool {
            return GreeterService.chooseSession(id);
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
