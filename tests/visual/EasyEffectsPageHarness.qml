import QtQuick
import Quickshell
import qs.core
import qs.modules.audio
import qs.services.audio

ShellRoot {
    id: root

    readonly property string view: Quickshell.env("QS_EASY_EFFECTS_VIEW") || "input"
    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null

    PanelWindow {
        screen: root.targetScreen
        anchors.top: true
        anchors.right: true
        implicitWidth: 600
        implicitHeight: 300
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
        AudioPanelService.selectEffectsPipeline(root.view.startsWith("input") ? "input" : "output");
        AudioPanelService.selectEffectsSection(root.view === "tools" ? "tools" : root.view === "exclusions" ? "exclusions" : root.view.endsWith("presets") ? "presets" : "chain");
        EasyEffectsService.setConsumer("effects-visual-harness", true);
        effectsPage.addingEffect = root.view === "catalog";
    }

    Component.onDestruction: EasyEffectsService.setConsumer("effects-visual-harness", false)
}
