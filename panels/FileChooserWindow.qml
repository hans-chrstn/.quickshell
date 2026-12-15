import QtQuick
import QtQuick.Layouts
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
        color: Theme.chooserScrim
    }

    Item {
        id: chooserFrame
        anchors.centerIn: parent
        width: Math.min(920, Math.max(0, parent.width - Design.space24 * 2))
        height: Math.min(680, Math.max(0, parent.height - Design.space24 * 2))
        scale: root.visible && !FileChooserService.closing ? 1 : 0.95
        opacity: root.visible && !FileChooserService.closing ? 1 : 0

        Behavior on scale {
            enabled: !Design.reducedMotion
            SpatialSpring {
                phase: root.visible && !FileChooserService.closing ? "enter" : "exit"
            }
        }

        Behavior on opacity {
            enabled: FileChooserService.closing && !Design.reducedMotion
            NumberAnimation {
                duration: Design.motionTravelDuration
                easing.type: Design.motionStandardEasing
            }
        }

        GlassCard {
            anchors.fill: parent
            cornerRadius: Design.radiusPanel
            backdropAvailable: false

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Design.space24
                spacing: Design.space20

                Text {
                    Layout.fillWidth: true
                    text: FileChooserService.request?.title || "Choose File"
                    elide: Text.ElideRight
                    color: Theme.textPrimary
                    font.family: Design.fontDisplay
                    font.pixelSize: Design.typeDisplay
                    font.weight: Font.DemiBold
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Design.space20

                    FilePickerPlaces {
                        Layout.preferredWidth: 168
                        Layout.fillHeight: true
                        currentPath: pickerLoader.item?.currentPath || ""
                        onNavigate: path => pickerLoader.item?.enter(path)
                        onOperationFailed: message => {
                            if (pickerLoader.item)
                                pickerLoader.item.externalError = message;
                        }
                    }

                    Rectangle {
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        color: Theme.separatorStrong
                    }

                    Loader {
                        id: pickerLoader
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        active: root.visible
                        sourceComponent: FilePicker {
                            portalMode: true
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
    }
}
