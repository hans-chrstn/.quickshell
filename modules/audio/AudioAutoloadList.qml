import QtQuick
import "." as AudioComponents
import QtQuick.Controls
import QtQuick.Layouts
import qs.components
import qs.components.scrolling
import qs.core

Item {
    id: root

    required property var effects
    required property string pipeline
    required property var nodes
    property string selectedDeviceName: ""
    property string selectedPreset: ""
    readonly property var devices: (Array.isArray(nodes) ? nodes : []).filter(node => node?.ready === true && node?.role === (pipeline === "input" ? "input-device" : "output-device") && !String(node?.name || "").startsWith("easyeffects_")).sort((left, right) => String(left.displayName).localeCompare(String(right.displayName))).slice(0, 32)
    readonly property var profiles: effects?.control?.autoload?.[pipeline] || []
    readonly property var selectedDevice: devices.find(node => node.name === selectedDeviceName) || null
    readonly property string assignedPreset: {
        const matches = profiles.filter(profile => profile.device === selectedDeviceName);
        return matches.length === 1 ? String(matches[0].preset || "") : "";
    }
    readonly property bool ready: effects?.control?.autoloadSupported === true && effects?.control?.ready === true && effects?.busy !== true

    signal assignRequested(string pipeline, string preset, string device)
    signal removeRequested(string pipeline, string preset, string device, string route)

    onDevicesChanged: {
        if (!devices.some(node => node.name === selectedDeviceName))
            selectedDeviceName = devices[0]?.name || "";
    }
    onAssignedPresetChanged: selectedPreset = assignedPreset

    RowLayout {
        anchors.fill: parent
        visible: root.effects?.control?.autoloadSupported === true
        spacing: Design.space12

        ColumnLayout {
            Layout.preferredWidth: 220
            Layout.minimumWidth: 220
            Layout.maximumWidth: 220
            Layout.fillHeight: true
            spacing: Design.space8

            Text {
                Layout.fillWidth: true
                text: "Devices"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeLabel
            }

            ListView {
                id: deviceList
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(150, Math.max(52, root.devices.length * 48))
                model: root.devices
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                reuseItems: true
                ScrollBar.vertical: MinimalScrollBar {}

                delegate: HighlightableSurface {
                    required property var modelData
                    width: deviceList.width
                    height: 46
                    selected: root.selectedDeviceName === modelData.name
                    baseColor: "transparent"
                    cornerRadius: Design.radiusControl
                    accessibleName: "Assign a preset to " + modelData.displayName
                    onSurfaceActivated: root.selectedDeviceName = modelData.name

                    Text {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: Design.space8
                        anchors.rightMargin: Design.space8
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.displayName
                        color: Theme.textPrimary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                        elide: Text.ElideRight
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: "Assigned"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeLabel
            }

            ListView {
                id: assignmentList
                Layout.fillWidth: true
                Layout.fillHeight: true
                model: root.profiles
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                reuseItems: true
                ScrollBar.vertical: MinimalScrollBar {}

                delegate: Item {
                    required property var modelData
                    width: assignmentList.width
                    height: 50

                    Column {
                        anchors.left: parent.left
                        anchors.right: removeButton.left
                        anchors.leftMargin: Design.space8
                        anchors.rightMargin: Design.space4
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Text {
                            width: parent.width
                            text: modelData.description || modelData.device
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeLabel
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: modelData.preset
                            color: Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeLabel
                            elide: Text.ElideRight
                        }
                    }

                    GlyphButton {
                        id: removeButton
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        glyph: "close"
                        enabled: root.ready
                        accessibleName: "Remove " + modelData.preset + " from " + (modelData.description || modelData.device)
                        onActivated: root.removeRequested(root.pipeline, modelData.preset, modelData.device, modelData.route)
                    }
                }
            }
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            color: Theme.separator
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Design.space8

            Text {
                Layout.fillWidth: true
                text: root.selectedDevice ? root.selectedDevice.displayName : "Select a device"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeLabel
                elide: Text.ElideRight
            }

            AudioComponents.AudioPresetList {
                Layout.fillWidth: true
                Layout.fillHeight: true
                effects: root.effects
                pipeline: root.pipeline
                assignmentMode: true
                markedPreset: root.assignedPreset
                selectedPreset: root.selectedPreset
                enabled: root.ready && root.selectedDevice !== null
                onSelectionRequested: preset => root.selectedPreset = preset
                onPresetRequested: (targetPipeline, preset) => root.assignRequested(targetPipeline, preset, root.selectedDeviceName)
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: root.effects?.control?.autoloadSupported !== true
        text: "Device presets need the updated EasyEffects service"
        color: Theme.textSecondary
        font.family: Design.fontText
        font.pixelSize: Design.typeBody
    }
}
