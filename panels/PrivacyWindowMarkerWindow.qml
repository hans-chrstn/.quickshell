import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.core
import qs.services.privacy
import qs.services.session
import qs.services.windows
import "../components" as LocalComponents
import "../services/privacy/PrivacyWindowModel.js" as PrivacyWindowModel
import "../services/windows/WindowModel.js" as WindowModel

PanelWindow {
    id: root

    required property var variantScreen
    readonly property var monitor: Hyprland.monitorFor(variantScreen)
    readonly property var markers: PrivacyWindowModel.visibleOnScreen(PrivacyActivityService.windowMarkers, variantScreen.name, monitor?.activeWorkspace?.id, WindowService.windows)

    screen: variantScreen
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: "transparent"
    exclusiveZone: 0
    aboveWindows: true
    focusable: false
    visible: markers.length > 0 && !LockController.locked
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    mask: Region {
        item: inputParkingTarget
    }

    Item {
        id: inputParkingTarget
        width: 0
        height: 0
    }

    Repeater {
        model: root.markers

        LocalComponents.PrivacyWindowMarker {
            id: marker
            required property var modelData
            readonly property var rectangle: WindowModel.cueRectangle(modelData, root.variantScreen)

            kind: modelData.kind
            visible: Boolean(rectangle)
            x: Math.max(4, Math.min(root.width - width - 4, (rectangle?.x || 0) + (rectangle?.width || 0) - (modelData.kind === "camera" ? 52 : 28)))
            y: Math.max(4, Math.min(root.height - height - 4, (rectangle?.y || 0) + 8))
        }
    }
}
