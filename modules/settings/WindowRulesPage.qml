import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.components.menus
import qs.components.scrolling
import qs.core
import qs.services.windows
import "../../services/windows"
import "../../services/windows/AppChoiceModel.js" as AppChoiceModel
import "../../services/windows/WindowRulesModel.js" as RulesModel

SettingPage {
    id: root

    IpcHandler {
        target: "window-rules-settings"

        function preview(appId: string): bool {
            if (!appId)
                return false;
            WindowRulesService.edit(appId);
            return true;
        }
    }

    readonly property var availableWindows: AppChoiceModel.runningApps(WindowService.windows, 8)

    Component.onCompleted: WindowService.refresh()

    property bool confirmRemove: false
    readonly property var draft: WindowRulesService.draft
    readonly property var normalizedDraft: RulesModel.normalizedRule(draft)

    Flickable {
        id: scroll
        anchors.fill: parent
        contentWidth: width
        contentHeight: content.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: MinimalScrollBar {}
        SmoothScrollBehavior {
            target: scroll
        }

        ColumnLayout {
            id: content
            width: scroll.width - Design.space8
            spacing: Design.space12

            SettingsHeader {
                title: "Window Rules"
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Design.space8

                SettingTextField {
                    id: appField
                    Layout.fillWidth: true
                    title: "App class"
                    value: root.draft?.appId || ""
                    placeholder: "Select a running window or enter its class"
                    onSubmitted: value => WindowRulesService.edit(value)
                }

                SettingButton {
                    label: "Edit"
                    onClicked: WindowRulesService.edit(appField.currentText())
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.draft === null && root.availableWindows.length > 0
                text: "Open windows"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
            }

            Repeater {
                model: root.draft === null ? root.availableWindows : []

                HighlightableSurface {
                    id: windowRow
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    baseColor: "transparent"
                    cornerRadius: Design.radiusControl
                    accessibleName: "Create rule for " + modelData.id
                    onSurfaceActivated: WindowRulesService.edit(modelData.id)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Design.space12
                        anchors.rightMargin: Design.space12
                        spacing: Design.space12

                        AppIdentity {
                            Layout.fillWidth: true
                            title: windowRow.modelData.name
                            subtitle: windowRow.modelData.subtitle
                            icon: windowRow.modelData.icon
                        }
                    }
                }
            }

            Repeater {
                model: WindowRulesService.rules

                HighlightableSurface {
                    id: savedRow
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: Design.minimumTouchTarget
                    selected: root.draft?.appId === modelData.appId
                    baseColor: "transparent"
                    cornerRadius: Design.radiusControl
                    accessibleName: "Edit rule for " + modelData.appId
                    onSurfaceActivated: WindowRulesService.edit(modelData.appId)

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: Design.space12
                        verticalAlignment: Text.AlignVCenter
                        text: savedRow.modelData.appId
                        color: Theme.textPrimary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                        elide: Text.ElideRight
                    }
                }
            }

            ContextRevealColumn {
                Layout.fillWidth: true
                expanded: root.draft !== null
                spacing: Design.space8

                SettingSection {
                    Layout.fillWidth: true
                    heading: "Placement"
                    sectionContent: ColumnLayout {
                        spacing: Design.space8

                        SettingChoiceRow {
                            Layout.fillWidth: true
                            title: "Workspace"
                            choices: [0, 1, 2, 3, 4, 5, "other"]
                            value: root.draft?.workspaceId > 5 ? "other" : root.draft?.workspaceId || 0
                            choiceWidth: 50
                            formatChoice: value => value === 0 ? "Any" : value === "other" ? "Other" : String(value)
                            onChoiceSelected: value => WindowRulesService.change("workspaceId", value === "other" ? 6 : value)
                        }

                        SettingTextField {
                            Layout.fillWidth: true
                            visible: root.draft?.workspaceId > 5
                            title: "Other workspace"
                            value: root.draft?.workspaceId > 5 ? String(root.draft.workspaceId) : ""
                            placeholder: "6–100"
                            onEdited: value => WindowRulesService.change("workspaceId", Number(value) || 0)
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Design.space8

                            Text {
                                Layout.fillWidth: true
                                text: "Display"
                                color: Theme.textSecondary
                                font.family: Design.fontText
                                font.pixelSize: Design.typeBody
                            }

                            SettingDropdownButton {
                                id: screenButton
                                label: root.draft?.screenName || "Any display"
                                onClicked: screenMenu.openFor(screenButton, 0, screenButton.height + Design.space4)
                            }
                        }
                    }
                }

                SettingSection {
                    Layout.fillWidth: true
                    heading: "Behavior"
                    sectionContent: ColumnLayout {
                        spacing: Design.space8

                        SettingChoiceRow {
                            Layout.fillWidth: true
                            title: "Float"
                            choices: [false, true]
                            value: root.draft?.floating || false
                            choiceWidth: 68
                            formatChoice: value => value ? "On" : "Off"
                            onChoiceSelected: value => WindowRulesService.change("floating", value)
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.draft?.floating || false
                            spacing: Design.space8

                            SettingTextField {
                                Layout.fillWidth: true
                                title: "Width"
                                value: root.draft?.width ? String(root.draft.width) : ""
                                placeholder: "Auto"
                                onEdited: value => WindowRulesService.change("width", Number(value) || 0)
                            }

                            SettingTextField {
                                Layout.fillWidth: true
                                title: "Height"
                                value: root.draft?.height ? String(root.draft.height) : ""
                                placeholder: "Auto"
                                onEdited: value => WindowRulesService.change("height", Number(value) || 0)
                            }
                        }

                        SettingChoiceRow {
                            Layout.fillWidth: true
                            title: "Leave focus"
                            choices: [false, true]
                            value: root.draft?.noInitialFocus || false
                            choiceWidth: 68
                            formatChoice: value => value ? "Yes" : "No"
                            onChoiceSelected: value => WindowRulesService.change("noInitialFocus", value)
                        }
                    }
                }

                SettingSection {
                    Layout.fillWidth: true
                    heading: "Review"
                    sectionContent: ColumnLayout {
                        spacing: Design.space8

                        Text {
                            Layout.fillWidth: true
                            text: RulesModel.description(root.normalizedDraft)
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                            wrapMode: Text.WordWrap
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "Other Hyprland rules for this app may also apply."
                            color: Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeCaption
                        }

                        Text {
                            Layout.fillWidth: true
                            text: WindowRulesService.matches.length ? WindowRulesService.matches.length + " open windows match" : "No open windows match"
                            color: Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeLabel
                        }

                        Repeater {
                            model: WindowRulesService.matches

                            Text {
                                required property var modelData
                                Layout.fillWidth: true
                                text: modelData.title + " · " + modelData.screenName + " · " + modelData.workspaceName
                                color: Theme.textSecondary
                                font.family: Design.fontText
                                font.pixelSize: Design.typeLabel
                                elide: Text.ElideRight
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: WindowRulesService.error.length > 0 || WindowRulesService.status.length > 0
                            text: WindowRulesService.error || WindowRulesService.status
                            color: WindowRulesService.error ? Theme.danger : Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeLabel
                            wrapMode: Text.WordWrap
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignRight
                            spacing: Design.space8

                            SettingButton {
                                visible: WindowRulesService.rules.some(rule => rule.appId === root.draft?.appId)
                                label: root.confirmRemove ? "Confirm remove" : "Remove"
                                dangerous: true
                                onClicked: {
                                    if (!root.confirmRemove) {
                                        root.confirmRemove = true;
                                        return;
                                    }
                                    WindowRulesService.remove(root.draft.appId);
                                    root.confirmRemove = false;
                                }
                            }

                            SettingButton {
                                label: WindowRulesService.applying ? "Applying" : "Apply rule"
                                enabled: !WindowRulesService.applying && root.normalizedDraft !== null
                                onClicked: WindowRulesService.applyDraft()
                            }
                        }
                    }
                }
            }
        }
    }

    ContextMenu {
        id: screenMenu
        maxHeight: 240
        actions: [
            {
                id: "",
                label: "Any display",
                selected: !root.draft?.screenName
            }
        ].concat(WindowRulesService.screenNames.map(name => ({
                    id: name,
                    label: name,
                    selected: root.draft?.screenName === name
                })))
        onActionTriggered: actionId => WindowRulesService.change("screenName", actionId)
    }
}
