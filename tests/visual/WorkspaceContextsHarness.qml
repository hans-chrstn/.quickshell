import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.core
import qs.modules.settings
import qs.services.contexts

ShellRoot {
    id: root

    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null

    IpcHandler {
        target: "contexts-review"

        function capture(): string {
            return WorkspaceContextService.capture("Writing")?.id || "";
        }

        function state(): string {
            return JSON.stringify(WorkspaceContextService.snapshot());
        }

        function select(): bool {
            const id = WorkspaceContextService.contexts[0]?.id || "";
            page.selectedId = id;
            return id.length > 0;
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

        WorkspaceContextsPage {
            id: page
            anchors.fill: parent
            anchors.margins: Design.space24
        }
    }
}
