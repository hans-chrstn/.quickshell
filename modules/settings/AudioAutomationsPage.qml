import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.components.menus
import qs.components.scrolling
import qs.core
import qs.services.audio
import qs.services.windows
import "../../services/audio/AudioAutomationModel.js" as AutomationModel
import "../../services/windows/AppChoiceModel.js" as AppChoiceModel

SettingPage {
    id: root

    property var draft: null
    property string status: ""
    property string pendingRemoveId: ""
    property int editingCondition: -1
    readonly property var validDraft: AutomationModel.normalizedRule(draft, AudioService.scenes)
    readonly property var appChoices: AppChoiceModel.runningApps(WindowService.windows, 24)
    readonly property var deviceChoices: AudioService.nodes.filter(node => node.ready === true && /^(output|input)-device:/.test(String(node.stableKey || ""))).slice(0, 24)
    readonly property bool editingDevice: (draft?.conditions || []).some(condition => condition.kind === "device")

    onEditingDeviceChanged: AudioService.setInventoryConsumer("audio-automation-editor", editingDevice)

    IpcHandler {
        target: "audio-automation-editor"

        function previewDraft(): bool {
            root.createRule();
            return true;
        }

        function previewAppChoices(): bool {
            if (!root.draft || root.appChoices.length === 0)
                return false;
            root.editingCondition = 0;
            return appMenu.openFor(root, root.width / 2, root.height / 2);
        }
    }

    Component.onCompleted: {
        WindowService.refresh();
        AudioService.setInventoryConsumer("audio-automation-editor", editingDevice);
    }
    Component.onDestruction: AudioService.setInventoryConsumer("audio-automation-editor", false)

    function createRule() {
        draft = {
            id: "audio-rule-" + Date.now().toString(36),
            name: "",
            enabled: false,
            logic: "all",
            conditions: [
                {
                    kind: "app",
                    value: appChoices[0]?.id || ""
                }
            ],
            action: "suggest",
            sceneId: AudioService.scenes[0]?.id || ""
        };
        status = "";
        pendingRemoveId = "";
    }

    function editRule(rule) {
        draft = JSON.parse(JSON.stringify(rule));
        status = "";
        pendingRemoveId = "";
    }

    function change(field, value) {
        draft = Object.assign({}, draft, {
            [field]: value
        });
    }

    function changeCondition(index, field, value) {
        const next = draft.conditions.slice();
        next[index] = Object.assign({}, next[index], {
            [field]: value
        });
        change("conditions", next);
    }

    function removeCondition(index) {
        change("conditions", draft.conditions.filter((_, position) => position !== index));
    }

    function saveRule() {
        if (!validDraft || !AudioAutomationService.save(validDraft)) {
            status = "Complete each condition and choose a saved Audio Scene.";
            return;
        }
        draft = JSON.parse(JSON.stringify(validDraft));
        status = "Saved. The rule watches for the next matching change.";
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

            RowLayout {
                Layout.fillWidth: true

                SettingsHeader {
                    Layout.fillWidth: true
                    title: "Audio Automations"
                }

                SettingButton {
                    label: "New rule"
                    enabled: AudioAutomationService.rules.length < 16 && AudioService.scenes.length > 0
                    onClicked: root.createRule()
                }
            }

            Text {
                Layout.fillWidth: true
                visible: AudioService.scenes.length === 0
                text: "Save an Audio Scene first. Rules use that saved setup as their action."
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                wrapMode: Text.WordWrap
            }

            Repeater {
                model: AudioAutomationService.rules

                HighlightableSurface {
                    id: savedRule
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: Design.minimumTouchTarget
                    selected: root.draft?.id === modelData.id
                    baseColor: "transparent"
                    cornerRadius: Design.radiusControl
                    accessibleName: "Edit " + modelData.name
                    onSurfaceActivated: root.editRule(modelData)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Design.space12
                        anchors.rightMargin: Design.space12
                        spacing: Design.space8

                        Text {
                            Layout.fillWidth: true
                            text: savedRule.modelData.name
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                            elide: Text.ElideRight
                        }

                        Text {
                            text: savedRule.modelData.enabled ? savedRule.modelData.action === "apply" ? "Apply" : "Suggest" : "Off"
                            color: Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeLabel
                        }
                    }
                }
            }

            ContextRevealColumn {
                Layout.fillWidth: true
                expanded: root.draft !== null
                spacing: Design.space12

                SettingSection {
                    Layout.fillWidth: true
                    heading: "Rule"
                    sectionContent: ColumnLayout {
                        spacing: Design.space8

                        SettingTextField {
                            Layout.fillWidth: true
                            title: "Name"
                            value: root.draft?.name || ""
                            onEdited: value => root.change("name", value)
                        }

                        SettingToggle {
                            Layout.fillWidth: true
                            title: "Enabled"
                            description: ""
                            checked: root.draft?.enabled || false
                            onToggled: value => root.change("enabled", value)
                        }
                    }
                }

                SettingSection {
                    Layout.fillWidth: true
                    heading: "When"
                    sectionContent: ColumnLayout {
                        spacing: Design.space12

                        SettingChoiceRow {
                            Layout.fillWidth: true
                            title: "Combine"
                            choices: ["all", "any"]
                            value: root.draft?.logic || "all"
                            choiceWidth: 88
                            formatChoice: value => value === "all" ? "All match" : "Any match"
                            onChoiceSelected: value => root.change("logic", value)
                        }

                        Repeater {
                            model: root.draft?.conditions || []

                            ColumnLayout {
                                id: conditionRow
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true
                                spacing: Design.space8

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Design.space8

                                    SettingDropdownButton {
                                        id: typeButton
                                        Layout.fillWidth: true
                                        label: conditionRow.modelData.kind === "app" ? "App open" : conditionRow.modelData.kind === "title" ? "Window title" : "Audio device"
                                        onClicked: {
                                            root.editingCondition = conditionRow.index;
                                            typeMenu.openFor(typeButton, 0, typeButton.height + Design.space4);
                                        }
                                    }

                                    SettingButton {
                                        label: conditionRow.modelData.not ? "Not" : "Is"
                                        accessibleName: conditionRow.modelData.not ? "Exclude this condition" : "Require this condition"
                                        onClicked: root.changeCondition(conditionRow.index, "not", !conditionRow.modelData.not)
                                    }

                                    GlyphButton {
                                        glyph: "close"
                                        accessibleName: "Remove condition"
                                        enabled: root.draft?.conditions?.length > 1
                                        onActivated: root.removeCondition(conditionRow.index)
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Design.space8

                                    SettingTextField {
                                        Layout.fillWidth: true
                                        visible: conditionRow.modelData.kind !== "device"
                                        title: conditionRow.modelData.kind === "app" ? "App class" : "Title contains"
                                        value: conditionRow.modelData.value
                                        onEdited: value => root.changeCondition(conditionRow.index, "value", value)
                                    }

                                    SettingDropdownButton {
                                        id: valueButton
                                        Layout.fillWidth: conditionRow.modelData.kind === "device"
                                        visible: conditionRow.modelData.kind !== "title"
                                        label: conditionRow.modelData.kind === "app" ? "Running apps" : root.deviceChoices.find(node => node.stableKey === conditionRow.modelData.value)?.name || "Choose device"
                                        onClicked: {
                                            root.editingCondition = conditionRow.index;
                                            if (conditionRow.modelData.kind === "app")
                                                appMenu.openFor(valueButton, 0, valueButton.height + Design.space4);
                                            else
                                                deviceMenu.openFor(valueButton, 0, valueButton.height + Design.space4);
                                        }
                                    }
                                }
                            }
                        }

                        SettingButton {
                            label: "Add condition"
                            enabled: (root.draft?.conditions?.length || 0) < 4
                            onClicked: root.change("conditions", root.draft.conditions.concat([
                                {
                                    kind: "title",
                                    value: ""
                                }
                            ]))
                        }
                    }
                }

                SettingSection {
                    Layout.fillWidth: true
                    heading: "Then"
                    sectionContent: ColumnLayout {
                        spacing: Design.space12

                        SettingDropdownButton {
                            id: sceneButton
                            Layout.fillWidth: true
                            label: AudioService.scenes.find(scene => scene.id === root.draft?.sceneId)?.name || "Choose Audio Scene"
                            onClicked: sceneMenu.openFor(sceneButton, 0, sceneButton.height + Design.space4)
                        }

                        SettingChoiceRow {
                            Layout.fillWidth: true
                            title: "Action"
                            choices: ["suggest", "apply"]
                            value: root.draft?.action || "suggest"
                            choiceWidth: 140
                            formatChoice: value => value === "apply" ? "Apply automatically" : "Suggest first"
                            onChoiceSelected: value => root.change("action", value)
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.validDraft ? AutomationModel.matches(root.validDraft, WindowService.windows, AudioService.nodes) ? "Matches now. It will fire on the next transition into this state." : "Waiting for a matching change." : "Complete the rule to preview its match."
                            color: Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeLabel
                            wrapMode: Text.WordWrap
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: root.status.length > 0
                            text: root.status
                            color: Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeLabel
                            wrapMode: Text.WordWrap
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignRight
                            spacing: Design.space8

                            SettingButton {
                                visible: AudioAutomationService.rules.some(rule => rule.id === root.draft?.id)
                                label: root.pendingRemoveId === root.draft?.id ? "Confirm remove" : "Remove"
                                dangerous: true
                                onClicked: {
                                    if (root.pendingRemoveId !== root.draft.id) {
                                        root.pendingRemoveId = root.draft.id;
                                        return;
                                    }
                                    AudioAutomationService.remove(root.draft.id);
                                    root.draft = null;
                                    root.pendingRemoveId = "";
                                }
                            }

                            SettingButton {
                                label: "Save rule"
                                enabled: root.validDraft !== null
                                onClicked: root.saveRule()
                            }
                        }
                    }
                }
            }
        }
    }

    ContextMenu {
        id: typeMenu
        actions: [
            {
                id: "app",
                label: "App open",
                glyph: "apps"
            },
            {
                id: "title",
                label: "Window title contains",
                glyph: "window"
            },
            {
                id: "device",
                label: "Audio device connected",
                glyph: "volumeHigh"
            }
        ]
        onActionTriggered: id => {
            root.changeCondition(root.editingCondition, "kind", id);
            root.changeCondition(root.editingCondition, "value", id === "app" ? root.appChoices[0]?.id || "" : id === "device" ? root.deviceChoices[0]?.stableKey || "" : "");
        }
    }

    ContextMenu {
        id: appMenu
        maxHeight: 400
        actions: root.appChoices.map(app => ({
                    id: app.id,
                    label: app.name,
                    subtitle: app.subtitle,
                    icon: app.icon,
                    selected: root.draft?.conditions?.[root.editingCondition]?.value === app.id
                }))
        onActionTriggered: id => root.changeCondition(root.editingCondition, "value", id)
    }

    ContextMenu {
        id: deviceMenu
        maxHeight: 360
        actions: root.deviceChoices.map(device => ({
                    id: device.stableKey,
                    label: device.name || device.stableKey,
                    selected: root.draft?.conditions?.[root.editingCondition]?.value === device.stableKey
                }))
        onActionTriggered: id => root.changeCondition(root.editingCondition, "value", id)
    }

    ContextMenu {
        id: sceneMenu
        actions: AudioService.scenes.map(scene => ({
                    id: scene.id,
                    label: scene.name,
                    selected: root.draft?.sceneId === scene.id
                }))
        onActionTriggered: id => root.change("sceneId", id)
    }
}
