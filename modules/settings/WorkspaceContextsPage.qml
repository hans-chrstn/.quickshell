import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.components.menus
import qs.components.scrolling
import qs.core
import qs.services.audio
import qs.services.windows
import "../../services/contexts"
import "../../services/windows/WindowModel.js" as WindowModel

SettingPage {
    id: root

    property string selectedId: ""
    property string pendingRemoveId: ""
    property string error: ""
    readonly property var selected: WorkspaceContextService.contextFor(selectedId)
    readonly property var plan: WorkspaceContextService.plan(selectedId)
    readonly property string previewScreen: selected?.placements?.[0]?.screenName || ""
    readonly property var previewRects: selected?.placements?.filter(placement => placement.screenName === previewScreen && placement.preview.width > 0 && placement.preview.height > 0).map(placement => placement.preview) || []
    function currentPreview(screen) {
        return WindowService.windows.filter(window => window.screenName === screen.name).map(window => WindowModel.cueRectangle(window, screen)).filter(Boolean).map(rectangle => ({
                    x: rectangle.x / screen.width,
                    y: rectangle.y / screen.height,
                    width: rectangle.width / screen.width,
                    height: rectangle.height / screen.height
                }));
    }
    function currentWindowSummary(screen) {
        const names = [...new Set(WindowService.windows.filter(window => window.screenName === screen.name).map(window => window.appId || window.title).filter(Boolean))];
        return names.length ? names.slice(0, 3).join(" · ") + (names.length > 3 ? " · +" + (names.length - 3) : "") : "No open windows";
    }

    Component.onCompleted: WindowService.refresh()

    function createContext() {
        const result = WorkspaceContextService.capture(nameField.currentText());
        if (!result) {
            error = "Enter a name, up to twelve contexts.";
            return;
        }
        selectedId = result.id;
        nameField.clear();
        error = "";
    }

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
                title: "Workspace Contexts"
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Design.space12

                SettingTextField {
                    id: nameField
                    Layout.fillWidth: true
                    title: "Name"
                    placeholder: "Work, writing, play…"
                    onSubmitted: root.createContext()
                }

                SettingButton {
                    label: "Save current"
                    enabled: WorkspaceContextService.contexts.length < 12
                    onClicked: root.createContext()
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.error.length > 0
                text: root.error
                color: Theme.danger
                font.family: Design.fontText
                font.pixelSize: Design.typeLabel
            }

            Repeater {
                model: WorkspaceContextService.contexts.length === 0 ? Quickshell.screens : []

                RowLayout {
                    id: screenRow
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: Design.space16

                    WindowLocationPreview {
                        Layout.preferredWidth: Design.workspacePreviewWidth
                        Layout.preferredHeight: Design.workspacePreviewHeight
                        preview: root.currentPreview(screenRow.modelData)
                        Accessible.name: "Current windows on " + screenRow.modelData.name
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Design.space4

                        Text {
                            text: screenRow.modelData.name
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.currentWindowSummary(screenRow.modelData)
                            color: Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeLabel
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            Repeater {
                model: WorkspaceContextService.contexts

                HighlightableSurface {
                    id: row
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredHeight: Design.minimumTouchTarget
                    selected: root.selectedId === modelData.id
                    baseColor: "transparent"
                    cornerRadius: Design.radiusControl
                    accessibleName: modelData.name + " workspace context"
                    onSurfaceActivated: {
                        root.selectedId = modelData.id;
                        root.pendingRemoveId = "";
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Design.space12
                        anchors.rightMargin: Design.space12
                        spacing: Design.space8

                        Text {
                            Layout.fillWidth: true
                            text: row.modelData.name
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                            elide: Text.ElideRight
                        }

                        Text {
                            text: row.modelData.placements.length + " windows"
                            color: Theme.textSecondary
                            font.family: Design.fontMono
                            font.pixelSize: Design.typeLabel
                        }
                    }
                }
            }

            ContextRevealColumn {
                Layout.fillWidth: true
                expanded: root.selected !== null
                spacing: Design.space12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Design.space16

                    WindowLocationPreview {
                        Layout.preferredWidth: Design.workspacePreviewWidth
                        Layout.preferredHeight: Design.workspacePreviewHeight
                        preview: root.previewRects
                        Accessible.name: "Saved windows on " + root.previewScreen
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Design.space4

                        Text {
                            text: root.previewScreen || "No saved windows"
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.plan?.missing?.length ? root.plan.missing.length + " unavailable" : "Ready"
                            color: Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeLabel
                        }
                    }
                }

                SettingChoiceRow {
                    Layout.fillWidth: true
                    title: "Quiet mode"
                    choices: ["keep", "on", "off"]
                    value: root.selected?.doNotDisturb === null ? "keep" : root.selected?.doNotDisturb ? "on" : "off"
                    choiceWidth: 68
                    formatChoice: value => value === "keep" ? "Leave" : value === "on" ? "On" : "Off"
                    onChoiceSelected: value => WorkspaceContextService.update(root.selectedId, {
                            doNotDisturb: value === "keep" ? null : value === "on"
                        })
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Design.space8

                    SettingButton {
                        id: sceneButton
                        label: root.selected?.audioSceneId ? AudioService.scenes.find(scene => scene.id === root.selected.audioSceneId)?.name || "Missing audio scene" : "No audio scene"
                        onClicked: sceneMenu.openFor(sceneButton, 0, sceneButton.height + Design.space4)
                    }

                    SettingButton {
                        label: "Leave wallpapers"
                        visible: Object.keys(root.selected?.wallpapers || ({})).length > 0
                        onClicked: WorkspaceContextService.update(root.selectedId, {
                            wallpapers: ({})
                        })
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: Boolean(root.plan?.missing?.length)
                    text: root.plan?.missing?.slice(0, 4).join(" · ") || ""
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeLabel
                    wrapMode: Text.WordWrap
                }

                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: Design.space8

                    SettingButton {
                        label: root.pendingRemoveId === root.selectedId ? "Confirm remove" : "Remove"
                        dangerous: true
                        onClicked: {
                            if (root.pendingRemoveId !== root.selectedId) {
                                root.pendingRemoveId = root.selectedId;
                                return;
                            }
                            WorkspaceContextService.remove(root.selectedId);
                            root.selectedId = "";
                            root.pendingRemoveId = "";
                        }
                    }

                    SettingButton {
                        label: "Apply context"
                        onClicked: WorkspaceContextService.activate(root.selectedId)
                    }
                }
            }
        }
    }

    ContextMenu {
        id: sceneMenu
        maxHeight: 320
        actions: [
            {
                id: "none",
                label: "No audio scene"
            }
        ].concat(AudioService.scenes.map(scene => ({
                    id: scene.id,
                    label: scene.name
                })))
        onActionTriggered: id => WorkspaceContextService.update(root.selectedId, {
                audioSceneId: id === "none" ? "" : id
            })
    }
}
