import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.components.filepicker
import qs.core

ShellRoot {
    id: shellRoot
    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null

    PanelWindow {
        id: window
        screen: shellRoot.targetScreen
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        color: "transparent"
        exclusiveZone: 0
        aboveWindows: true
        focusable: true
        visible: shellRoot.targetScreen !== null

        Component.onCompleted: {
            const state = Quickshell.env("QS_FILEPICKER_STATE") || "new-folder";
            if (state === "trash")
                picker.startTrash("/tmp/example.txt", "example.txt");
            else if (state === "selected")
                picker.selectSaveFile("Blessing3-WarmReference.txt", Quickshell.env("HOME") + "/Blessing3-WarmReference.txt");
            else
                picker.startCreate(state);
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.chooserScrim
        }

        GlassCard {
            anchors.centerIn: parent
            width: Math.min(920, parent.width - Design.space24 * 2)
            height: Math.min(680, parent.height - Design.space24 * 2)
            cornerRadius: Design.radiusPanel
            backdropAvailable: false

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Design.space24
                spacing: Design.space20

                Text {
                    Layout.fillWidth: true
                    text: "Save File"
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
                        currentPath: picker.currentPath
                        onNavigate: path => picker.enter(path)
                    }

                    Rectangle {
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        color: Theme.separatorStrong
                    }

                    FilePicker {
                        id: picker
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        portalMode: true
                        mode: "save"
                        suggestedName: "example.txt"
                    }
                }
            }
        }
    }
}
