import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.core
import qs.modules.settings
import qs.services.windows

ShellRoot {
    id: root

    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null

    Component.onCompleted: {
        WindowRulesService.edit("org.example.Editor");
        WindowRulesService.change("workspaceId", 3);
        WindowRulesService.change("floating", true);
    }

    IpcHandler {
        target: "window-rules-review"
        function state(): string {
            return JSON.stringify(WindowRulesService.snapshot());
        }
        function prepare(): bool {
            if (!WindowRulesService.edit("inspire_probe_impossible_8f3d"))
                return false;
            return WindowRulesService.change("floating", true);
        }
        function apply(): bool {
            return WindowRulesService.applyDraft();
        }
        function remove(): bool {
            return WindowRulesService.remove("inspire_probe_impossible_8f3d");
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

        WindowRulesPage {
            anchors.fill: parent
            anchors.margins: Design.space24
        }
    }
}
