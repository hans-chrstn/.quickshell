import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.core
import qs.services.display

PanelWindow {
    id: root

    required property var variantScreen
    readonly property string screenName: variantScreen?.name || ""
    readonly property int number: DisplaySettingsService.monitors.findIndex(item => item.name === screenName) + 1

    screen: variantScreen
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: "transparent"
    exclusiveZone: 0
    aboveWindows: true
    focusable: false
    visible: DisplaySettingsService.identifyingName === screenName || DisplaySettingsService.identifyingName === "all"
    mask: Region {
        item: badge
    }

    GlassPanelSurface {
        id: badge
        anchors.centerIn: parent
        width: 250
        height: 148
        cornerRadius: Design.radiusPanel

        Text {
            anchors.centerIn: parent
            text: root.number + "\n" + root.screenName
            color: Theme.textPrimary
            font.family: Design.fontDisplay
            font.pixelSize: Design.typeTitle
            font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
