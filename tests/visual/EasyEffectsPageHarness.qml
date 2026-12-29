import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.modules.audio
import qs.services.audio

ShellRoot {
    id: root

    readonly property string view: Quickshell.env("QS_EASY_EFFECTS_VIEW") || "input"
    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null

    IpcHandler {
        target: "effects-preview"
        function outputPicker(open: bool): bool {
            effectsPage.outputPickerOpen = open;
            return true;
        }
        function selectEffect(id: string): bool {
            return effectsPage.selectPlugin(id);
        }
        function actions(): bool {
            return AudioPanelService.showEffectsActions();
        }
    }

    PanelWindow {
        screen: root.targetScreen
        anchors.top: true
        anchors.right: true
        implicitWidth: Design.controlAudioBodyWidth
        implicitHeight: Design.controlAudioBodyHeight
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: Design.radiusPanel
            color: Theme.glassPanelExpanded
            border.width: 1
            border.color: Theme.glassPanelStroke

            AudioEffectsPage {
                id: effectsPage
                anchors.fill: parent
            }
        }
    }

    Component.onCompleted: {
        AudioPanelService.open("DP-1");
        AudioPanelService.selectPage("effects");
        AudioPanelService.selectEffectsPipeline(root.view.startsWith("input") ? "input" : "output");
        AudioPanelService.selectEffectsSection(root.view === "tools" || root.view === "output-picker" ? "tools" : root.view === "exclusions" ? "exclusions" : root.view.endsWith("presets") || root.view.endsWith("devices") ? "presets" : "chain");
        EasyEffectsService.setConsumer("effects-visual-harness", true);
        AudioService.setInventoryConsumer("effects-visual-harness", root.view === "tools" || root.view === "output-picker" || root.view === "exclusions" || root.view.endsWith("devices"));
        effectsPage.addingEffect = root.view === "catalog";
        effectsPage.outputPickerOpen = root.view === "output-picker";
        effectsPage.devicePresetView = root.view.endsWith("devices");
    }

    Component.onDestruction: {
        EasyEffectsService.setConsumer("effects-visual-harness", false);
        AudioService.setInventoryConsumer("effects-visual-harness", false);
    }
}
