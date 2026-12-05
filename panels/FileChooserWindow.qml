import QtQuick
import Quickshell
import qs.components
import qs.components.filepicker
import qs.core
import qs.services.filechooser

PanelWindow {
    id: root

    required property var variantScreen
    readonly property string screenName: variantScreen?.name || ""
    screen: variantScreen
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: "transparent"
    exclusiveZone: 0
    aboveWindows: true
    focusable: visible && !FileChooserService.closing
    visible: FileChooserService.active && FileChooserService.targetScreenName === screenName

    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
    }

    Item {
        id: chooserFrame
        anchors.centerIn: parent
        width: Math.min(760, Math.max(0, parent.width - Design.space24 * 2))
        height: Math.min(650, Math.max(0, parent.height - Design.space24 * 2))
        scale: root.visible && !FileChooserService.closing ? 1 : 0.95
        opacity: root.visible && !FileChooserService.closing ? 1 : 0

        Behavior on scale {
            enabled: !Design.reducedMotion
            SpatialSpring {
                phase: root.visible && !FileChooserService.closing ? "enter" : "exit"
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Design.motionTravelDuration
                easing.type: Design.motionStandardEasing
            }
        }

        GlassCard {
            anchors.fill: parent
            cornerRadius: Design.radiusPanel
        }

        Column {
            anchors.fill: parent
            anchors.margins: Design.space24
            spacing: Design.space16

            Text {
                width: parent.width
                text: FileChooserService.request?.title || "Choose File"
                elide: Text.ElideRight
                color: Theme.textPrimary
                font.family: Design.fontDisplay
                font.pixelSize: Design.typeTitle
                font.weight: Font.DemiBold
            }

            Loader {
                id: pickerLoader
                width: parent.width
                height: Math.max(0, parent.height - 40)
                active: root.visible
                sourceComponent: FilePicker {
                    mode: FileChooserService.request?.mode === "save-files" ? "save-files" : FileChooserService.request?.directory ? "directory" : FileChooserService.request?.mode === "save" ? "save" : "files"
                    initialPath: FileChooserService.request?.folder || Quickshell.env("HOME") || "/"
                    maximumSelection: FileChooserService.request?.multiple ? 64 : 1
                    suggestedName: FileChooserService.request?.name || ""
                    suggestedFiles: FileChooserService.request?.files || []
                    fileFilters: FileChooserService.request?.filters || []
                    activeFilterIndex: FileChooserService.request?.initialFilter || 0
                    choiceDefinitions: FileChooserService.request?.choices || []
                    acceptLabel: FileChooserService.request?.acceptLabel || (FileChooserService.request?.mode === "open" ? "Open" : "")
                    onAccepted: paths => FileChooserService.finish(paths, 0, activeFilterIndex, selectedChoices)
                    onCanceled: FileChooserService.cancel()
                }
            }
        }
    }
}
