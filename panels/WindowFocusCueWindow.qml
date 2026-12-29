import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services.config
import qs.services.windows
import "../components" as LocalComponents
import "../services/windows/WindowModel.js" as WindowModel

PanelWindow {
    id: root

    required property var variantScreen
    readonly property var target: WindowService.cue
    readonly property var rectangle: WindowModel.cueRectangle(target, variantScreen)
    readonly property var monitor: Hyprland.monitorFor(variantScreen)

    screen: variantScreen
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: "transparent"
    exclusiveZone: 0
    aboveWindows: true
    focusable: false
    visible: Boolean(rectangle) && (target?.pinned || target?.workspaceId === monitor?.activeWorkspace?.id)
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    mask: Region {
        item: inputParkingTarget
    }

    Item {
        id: inputParkingTarget
        width: 0
        height: 0
    }

    LocalComponents.WindowFocusSpotlight {
        anchors.fill: parent
        rectangle: root.rectangle
        strength: ConfigService.windowFocusCueSpotlightStrength
        duration: WindowService.focusEffect?.duration || Design.windowFocusCueDuration
        active: root.visible && ConfigService.windowFocusCueScope === "spotlight"
    }

    LocalComponents.WindowFocusEffect {
        visible: Boolean(root.rectangle)
        x: root.rectangle?.x || 0
        y: root.rectangle?.y || 0
        width: root.rectangle?.width || 0
        height: root.rectangle?.height || 0
        effect: WindowService.focusEffect || ({})
        active: root.visible
    }
}
