import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.components
import qs.components.menus
import qs.core
import qs.services.display
import qs.services.settings
import "../../services/display/DisplayLayoutModel.js" as DisplayLayoutModel

SettingPage {
    id: root

    readonly property var selected: DisplaySettingsService.draft
    readonly property var previewMonitors: DisplaySettingsService.monitors.map(record => record.name === root.selected?.name ? root.selected : record)
    readonly property var layoutBounds: DisplayLayoutModel.layout(previewMonitors)
    readonly property real diagramScale: Math.max(0.05, Math.min((diagram.width - 32) / layoutBounds.width, (diagram.height - 28) / layoutBounds.height))
    readonly property bool changed: {
        const previous = DisplaySettingsService.monitors.find(record => record.name === root.selected?.name);
        return Boolean(previous && ["mode", "scale", "transform", "x", "y"].some(key => previous[key] !== root.selected[key]));
    }
    property bool initialSelectionDone: false

    Component.onCompleted: DisplaySettingsService.setActive(true)
    Component.onDestruction: DisplaySettingsService.setActive(false)
    Connections {
        target: DisplaySettingsService
        function onMonitorsChanged() {
            if (!root.initialSelectionDone && DisplaySettingsService.monitors.some(item => item.name === SettingsService.targetScreenName)) {
                DisplaySettingsService.select(SettingsService.targetScreenName);
                root.initialSelectionDone = true;
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Design.space12

        RowLayout {
            Layout.fillWidth: true
            SettingsHeader {
                title: "Displays"
            }
            Item {
                Layout.fillWidth: true
            }
            GlyphButton {
                glyph: "refresh"
                accessibleName: "Refresh displays"
                enabled: !DisplaySettingsService.busy && !DisplaySettingsService.awaitingConfirmation
                onActivated: DisplaySettingsService.refresh()
            }
            GlyphButton {
                glyph: "monitor"
                accessibleName: "Identify displays"
                onActivated: DisplaySettingsService.identify("")
            }
        }

        Rectangle {
            id: diagram
            Layout.fillWidth: true
            Layout.preferredHeight: 222
            radius: Design.radiusGrouped
            color: Theme.fillSubtle
            border.color: Theme.separatorQuiet
            clip: true

            Repeater {
                model: root.previewMonitors

                Rectangle {
                    id: monitorCard
                    required property var modelData
                    readonly property var size: DisplayLayoutModel.geometry(modelData)
                    readonly property bool selected: modelData.name === root.selected?.name
                    property point pressPoint: Qt.point(0, 0)
                    property point originPoint: Qt.point(0, 0)

                    x: 16 + (modelData.x - root.layoutBounds.minX) * root.diagramScale
                    y: 14 + (modelData.y - root.layoutBounds.minY) * root.diagramScale
                    width: Math.max(44, size.width * root.diagramScale)
                    height: Math.max(36, size.height * root.diagramScale)
                    radius: Design.radiusControl
                    color: selected ? Theme.fillSelected : Theme.fillElevated
                    border.width: selected ? 2 : 1
                    border.color: selected ? Theme.accent : Theme.separatorStrong
                    clip: true

                    Column {
                        anchors.centerIn: parent
                        width: Math.max(0, parent.width - Design.space12)
                        spacing: Design.space2
                        Text {
                            width: parent.width
                            text: monitorCard.modelData.name
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                            font.weight: Font.DemiBold
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            visible: monitorCard.width > 90
                            text: monitorCard.modelData.label
                            color: Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeLabel
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: !DisplaySettingsService.awaitingConfirmation && !DisplaySettingsService.busy
                        cursorShape: Qt.OpenHandCursor
                        onPressed: mouse => {
                            DisplaySettingsService.select(monitorCard.modelData.name);
                            monitorCard.pressPoint = mapToItem(diagram, mouse.x, mouse.y);
                            monitorCard.originPoint = Qt.point(monitorCard.modelData.x, monitorCard.modelData.y);
                        }
                        onPositionChanged: mouse => {
                            if (!pressed)
                                return;
                            const point = mapToItem(diagram, mouse.x, mouse.y);
                            DisplaySettingsService.updateDraft({
                                x: Math.round((monitorCard.originPoint.x + (point.x - monitorCard.pressPoint.x) / root.diagramScale) / 10) * 10,
                                y: Math.round((monitorCard.originPoint.y + (point.y - monitorCard.pressPoint.y) / root.diagramScale) / 10) * 10
                            });
                        }
                        Accessible.role: Accessible.Button
                        Accessible.name: "Select and arrange " + monitorCard.modelData.name
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Design.space8
            Text {
                Layout.fillWidth: true
                text: root.selected ? root.selected.label + " · " + root.selected.name : "No displays found"
                color: Theme.textPrimary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            GlyphButton {
                glyph: "monitor"
                accessibleName: "Identify " + (root.selected?.name || "display")
                enabled: Boolean(root.selected)
                onActivated: DisplaySettingsService.identify(root.selected.name)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: "Resolution · refresh"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
            }
            SettingButton {
                id: modeButton
                label: root.selected?.mode?.replace("@", "  ·  ") || "Unavailable"
                enabled: Boolean(root.selected) && !DisplaySettingsService.awaitingConfirmation
                onClicked: modeMenu.openFor(modeButton, modeButton.width, modeButton.height)
            }
        }

        SettingChoiceRow {
            Layout.fillWidth: true
            title: "Scale"
            choices: [0.75, 1, 1.25, 1.5, 2]
            value: root.selected?.scale || 1
            choiceWidth: 46
            formatChoice: value => value + "×"
            onChoiceSelected: value => DisplaySettingsService.updateDraft({
                    scale: value
                })
        }

        SettingChoiceRow {
            Layout.fillWidth: true
            title: "Rotation"
            choices: [0, 1, 2, 3]
            value: root.selected?.transform ?? 0
            choiceWidth: 42
            formatChoice: value => ["0°", "90°", "180°", "270°"][value]
            onChoiceSelected: value => DisplaySettingsService.updateDraft({
                    transform: value
                })
        }

        Text {
            Layout.fillWidth: true
            visible: DisplaySettingsService.error.length > 0
            text: DisplaySettingsService.error
            color: Theme.danger
            font.family: Design.fontText
            font.pixelSize: Design.typeLabel
            wrapMode: Text.Wrap
        }

        Item {
            Layout.fillHeight: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Design.space8
            Item {
                Layout.fillWidth: true
            }
            Text {
                visible: DisplaySettingsService.awaitingConfirmation
                text: "Reverting in " + DisplaySettingsService.secondsRemaining + "s"
                color: Theme.textSecondary
                font.family: Design.fontMono
                font.pixelSize: Design.typeBody
            }
            SettingButton {
                visible: DisplaySettingsService.awaitingConfirmation
                label: "Revert"
                onClicked: DisplaySettingsService.revert()
            }
            SettingButton {
                visible: DisplaySettingsService.awaitingConfirmation
                label: "Keep"
                onClicked: DisplaySettingsService.confirm()
            }
            SettingButton {
                visible: !DisplaySettingsService.awaitingConfirmation
                label: "Apply"
                enabled: root.changed && !DisplaySettingsService.busy
                onClicked: DisplaySettingsService.apply()
            }
        }
    }

    ContextMenu {
        id: modeMenu
        maxHeight: 320
        actions: (root.selected?.modes || []).map(item => ({
                    id: item.name,
                    label: item.name.replace("@", "  ·  ") + "Hz"
                }))
        onActionTriggered: mode => DisplaySettingsService.updateDraft({
                mode: mode
            })
    }
}
