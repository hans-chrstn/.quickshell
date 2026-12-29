import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.core
import qs.modules.settings
import qs.services.config

ShellRoot {
    id: root

    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null

    IpcHandler {
        target: "focus-cue-review"

        function create(): bool {
            page.createCue();
            return page.editingId.length > 0;
        }

        function remove(): bool {
            if (!page.editingId)
                return false;
            const id = page.editingId;
            page.requestRemove(id);
            const confirmationVisible = page.pendingRemoveId === id;
            page.requestRemove(id);
            return confirmationVisible && page.editingId.length === 0;
        }

        function edit(): bool {
            if (!page.editingId)
                return false;
            page.draftName = "Review cue";
            page.draftDuration = 940;
            page.draftWash = 0.24;
            page.draftOutlineColor = "#ff8800";
            page.draftWashColor = "#22ccaa";
            page.draftOutlineOpacity = 0.65;
            page.saveCue();
            return ConfigService.windowFocusCueCustomPresets.some(cue => cue.id === page.editingId && cue.name === "Review cue" && cue.duration === 940 && cue.wash === 0.24 && cue.outlineColor === "#ff8800" && cue.washColor === "#22ccaa" && cue.outlineOpacity === 0.65);
        }

        function scrollBottom(): bool {
            const flickable = page.children.find(child => child.contentY !== undefined && child.contentHeight !== undefined);
            if (!flickable)
                return false;
            flickable.contentY = Math.max(0, flickable.contentHeight - flickable.height);
            return true;
        }

        function scrollTop(): bool {
            const flickable = page.children.find(child => child.contentY !== undefined && child.contentHeight !== undefined);
            if (!flickable)
                return false;
            flickable.contentY = 0;
            return true;
        }

        function directColor(): bool {
            ConfigService.setWindowFocusCueColor("#ff8800");
            ConfigService.setWindowFocusCueScope("spotlight");
            ConfigService.setWindowFocusCueSpotlightStrength(0.48);
            page.replay();
            return ConfigService.windowFocusCueColor === "#ff8800" && ConfigService.windowFocusCueScope === "spotlight" && ConfigService.windowFocusCueSpotlightStrength === 0.48;
        }

        function state(): string {
            return JSON.stringify({
                selected: ConfigService.windowFocusCuePresetId,
                color: ConfigService.windowFocusCueColor,
                scope: ConfigService.windowFocusCueScope,
                spotlightStrength: ConfigService.windowFocusCueSpotlightStrength,
                customCount: ConfigService.windowFocusCueCustomPresets.length,
                editing: page.editingId,
                custom: ConfigService.windowFocusCueCustomPresets
            });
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

        WindowFocusSettingsPage {
            id: page
            anchors.fill: parent
            anchors.margins: Design.space24
        }
    }
}
