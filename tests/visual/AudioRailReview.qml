import QtQuick
import Quickshell
import Quickshell.Io
import qs.panels
import qs.services.audio
import qs.services.controlcenter

ShellRoot {
    Component.onCompleted: ControlCenterService.openPinnedItem("audio", "DP-1")

    IpcHandler {
        target: "audio-review"

        function page(pageId: string): bool {
            return AudioPanelService.selectPage(pageId);
        }

        function probe(name: string): string {
            const component = Qt.createComponent(Qt.resolvedUrl("modules/audio/" + name + ".qml"));
            return JSON.stringify({
                status: component.status,
                error: component.errorString()
            });
        }

        function probePath(relativePath: string): string {
            const component = Qt.createComponent(Qt.resolvedUrl(relativePath));
            return JSON.stringify({
                status: component.status,
                error: component.errorString()
            });
        }
    }

    RightRailWindow {
        screen: Quickshell.screens.find(screen => screen.name === "DP-1")
        focusGrabEnabled: false
    }
}
