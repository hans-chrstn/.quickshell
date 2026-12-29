import QtQuick
import qs.components
import qs.core
import qs.services.contexts
import "../services/contexts"

Item {
    id: root

    width: 272
    height: 50
    opacity: DeviceHandoffService.visible ? 1 : 0
    transformOrigin: Item.Right
    scale: DeviceHandoffService.visible ? 1 : 0.95
    visible: opacity > 0
    enabled: DeviceHandoffService.visible

    Behavior on opacity {
        NumberAnimation {
            duration: Design.reducedMotion ? 0 : Design.motionStateDuration
            easing.type: Easing.OutCubic
        }
    }

    Behavior on scale {
        enabled: !Design.reducedMotion
        SpatialSpring {
            phase: DeviceHandoffService.visible ? "enter" : "exit"
        }
    }

    GlassPanelSurface {
        anchors.fill: parent
        cornerRadius: Design.radiusGrouped
        backdropAvailable: true
    }

    IslandGlyph {
        x: Design.space12
        anchors.verticalCenter: parent.verticalCenter
        width: 19
        height: 19
        name: DeviceHandoffService.suggestion?.kind === "display" ? "monitor" : "volumeHigh"
        glyphColor: Theme.textPrimary
    }

    Text {
        x: 40
        y: 8
        width: 147
        text: DeviceHandoffService.suggestion?.title || ""
        color: Theme.textPrimary
        font.family: Design.fontText
        font.pixelSize: Design.typeBody
        font.weight: Font.DemiBold
        elide: Text.ElideRight
    }

    Text {
        x: 40
        y: 28
        width: 147
        text: DeviceHandoffService.suggestion?.detail || ""
        color: Theme.textSecondary
        font.family: Design.fontText
        font.pixelSize: Design.typeCaption
        elide: Text.ElideRight
    }

    GlyphButton {
        x: 188
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        glyph: "launch"
        accessibleName: "Apply " + (DeviceHandoffService.suggestion?.title || "suggestion")
        onActivated: DeviceHandoffService.apply()
    }

    GlyphButton {
        x: 228
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        glyph: "close"
        accessibleName: "Dismiss device suggestion"
        onActivated: DeviceHandoffService.dismiss()
    }
}
