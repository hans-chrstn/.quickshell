import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.core
import qs.modules.settings
import qs.services.shortcuts

ShellRoot {
    id: root

    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null

    IpcHandler {
        target: "shortcuts-review"

        function state(): string {
            return JSON.stringify(ShortcutExplorerService.snapshot());
        }

        function refresh(): bool {
            return ShortcutExplorerService.refresh();
        }
    }

    PanelWindow {
        screen: root.targetScreen
        visible: root.targetScreen !== null
        anchors.top: true
        anchors.right: true
        implicitWidth: 790
        implicitHeight: 750
        color: "transparent"
        exclusiveZone: 0
        focusable: false
        aboveWindows: true
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        mask: Region {
            item: inputParkingTarget
        }

        Item {
            id: inputParkingTarget
            width: 0
            height: 0
        }

        GlassCard {
            anchors.fill: parent
            cornerRadius: Design.radiusPanel
        }

        ShortcutExplorerPage {
            anchors.fill: parent
            anchors.margins: Design.space24
        }
    }
}
