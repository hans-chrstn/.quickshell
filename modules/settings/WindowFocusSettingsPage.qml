import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.components.scrolling
import qs.core
import qs.services.config
import "../../components" as LocalComponents
import "../../services/windows/WindowFocusEffectModel.js" as EffectModel

SettingPage {
    id: root

    property string editingId: ""
    property string pendingRemoveId: ""
    property string error: ""
    property string draftName: ""
    property string draftKind: "reveal"
    property real draftDuration: 700
    property real draftWash: 0.18
    property string draftWashColor: ""
    property real draftOutline: 2
    property string draftOutlineColor: ""
    property real draftOutlineOpacity: 1
    property real draftSpread: 0.018
    property string colorTarget: "outline"
    property bool previewActive: false
    property string previewOverrideKind: ""
    readonly property var choices: [
        {
            id: "off",
            name: "Off"
        }
    ].concat(EffectModel.builtinPresets(), ConfigService.windowFocusCueCustomPresets)
    readonly property var selectedEffect: EffectModel.resolved(ConfigService.windowFocusCuePresetId, ConfigService.windowFocusCueCustomPresets, ConfigService.windowFocusCueColor)
    readonly property var previewEffect: previewOverrideKind ? Object.assign({}, selectedEffect || {}, {
        kind: previewOverrideKind,
        wash: Math.max(0.18, selectedEffect?.wash || 0)
    }) : editingId ? ({
            kind: draftKind,
            duration: draftDuration,
            wash: draftWash,
            washColor: draftWashColor,
            outline: draftOutline,
            outlineColor: draftOutlineColor || ConfigService.windowFocusCueColor,
            outlineOpacity: draftOutlineOpacity,
            spread: draftSpread
        }) : selectedEffect

    Component.onCompleted: {
        const selected = ConfigService.windowFocusCueCustomPresets.find(cue => cue.id === ConfigService.windowFocusCuePresetId);
        if (selected)
            selectCue(selected, false);
    }

    function selectCue(preset, scrollEditor = true) {
        error = "";
        previewOverrideKind = "";
        pendingRemoveId = "";
        ConfigService.setWindowFocusCuePreset(preset.id);
        editingId = preset.id.startsWith("custom-") ? preset.id : "";
        if (editingId) {
            draftName = preset.name;
            draftKind = preset.kind;
            draftDuration = preset.duration;
            draftWash = preset.wash;
            draftWashColor = preset.washColor || "";
            draftOutline = preset.outline;
            draftOutlineColor = preset.outlineColor || "";
            draftOutlineOpacity = preset.outlineOpacity ?? 1;
            draftSpread = preset.spread;
            if (scrollEditor)
                Qt.callLater(() => root.scrollToEditor());
        }
        replay();
    }

    function scrollToEditor() {
        const maximum = Math.max(0, scroll.contentHeight - scroll.height);
        editorScroll.stop();
        editorScroll.from = scroll.contentY;
        editorScroll.to = Math.min(maximum, Math.max(0, editor.y - Design.space16));
        editorScroll.start();
    }

    function replay() {
        previewActive = false;
        replayTimer.restart();
    }

    function createCue() {
        let suffix = 1;
        let name = "Custom cue";
        while (ConfigService.windowFocusCueCustomPresets.some(cue => cue.name === name)) {
            ++suffix;
            name = "Custom cue " + suffix;
        }
        const result = EffectModel.create(name, ConfigService.windowFocusCuePresetId, ConfigService.windowFocusCueCustomPresets);
        if (!result)
            return;
        ConfigService.setWindowFocusCueCustomPresets(result.presets);
        selectCue(result.preset);
    }

    function saveCue() {
        const result = EffectModel.update(editingId, {
            name: nameField.currentText(),
            kind: draftKind,
            duration: draftDuration,
            wash: draftWash,
            washColor: draftWashColor,
            outline: draftOutline,
            outlineColor: draftOutlineColor,
            outlineOpacity: draftOutlineOpacity,
            spread: draftSpread
        }, ConfigService.windowFocusCueCustomPresets);
        if (!result) {
            error = "Enter a cue name.";
            return;
        }
        ConfigService.setWindowFocusCueCustomPresets(result.presets);
        selectCue(result.preset);
    }

    function removeCue(id = editingId) {
        const presets = EffectModel.remove(id, ConfigService.windowFocusCueCustomPresets);
        if (!presets)
            return;
        if (ConfigService.windowFocusCuePresetId === id)
            ConfigService.setWindowFocusCuePreset("reveal");
        ConfigService.setWindowFocusCueCustomPresets(presets);
        if (editingId === id)
            editingId = "";
        pendingRemoveId = "";
        error = "";
        replay();
    }

    function requestRemove(id) {
        if (pendingRemoveId !== id) {
            pendingRemoveId = id;
            return;
        }
        removeCue(id);
    }

    Timer {
        id: replayTimer
        interval: 40
        onTriggered: root.previewActive = Boolean(root.previewEffect)
    }

    NumberAnimation {
        id: editorScroll
        target: scroll
        property: "contentY"
        duration: Design.motionControlDuration
        easing.type: Design.motionStandardEasing
    }

    IpcHandler {
        target: "window-focus-settings"

        function preview(): bool {
            if (!root.previewEffect)
                return false;
            root.replay();
            return true;
        }

        function previewStyle(kind: string): bool {
            if (!["sweep", "sway"].includes(kind))
                return false;
            root.previewOverrideKind = kind;
            root.replay();
            return true;
        }

        function showEditor(): bool {
            if (!root.editingId)
                return false;
            root.scrollToEditor();
            return true;
        }
    }

    Flickable {
        id: scroll
        anchors.fill: parent
        contentWidth: width
        contentHeight: content.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        onMovementStarted: editorScroll.stop()
        ScrollBar.vertical: MinimalScrollBar {}
        SmoothScrollBehavior {
            target: scroll
        }
        ScrollEdgeFeedback {
            target: scroll
        }

        ColumnLayout {
            id: content
            width: scroll.width - Design.space8
            spacing: Design.space12

            SettingsHeader {
                title: "Window Focus Cue"
            }

            SettingSection {
                Layout.fillWidth: true
                heading: "Highlight style"

                sectionContent: ColumnLayout {
                    spacing: Design.space8

                    GridLayout {
                        Layout.fillWidth: true
                        columns: width >= 500 ? 2 : 1
                        columnSpacing: Design.space8
                        rowSpacing: Design.space4

                        Repeater {
                            model: root.choices

                            Item {
                                id: choiceRow
                                required property var modelData

                                Layout.fillWidth: true
                                Layout.preferredHeight: Design.minimumTouchTarget
                                RowLayout {
                                    anchors.fill: parent
                                    spacing: Design.space4

                                    HighlightableSurface {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: Design.minimumTouchTarget
                                        selected: ConfigService.windowFocusCuePresetId === choiceRow.modelData.id
                                        focused: hovered
                                        baseColor: "transparent"
                                        cornerRadius: Design.radiusControl
                                        accessibleName: choiceRow.modelData.name + " focus cue"
                                        onSurfaceActivated: root.selectCue(choiceRow.modelData)

                                        Text {
                                            anchors.left: parent.left
                                            anchors.leftMargin: Design.space12
                                            anchors.right: parent.right
                                            anchors.rightMargin: Design.space8
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: choiceRow.modelData.name
                                            color: parent.selected ? Theme.textPrimary : Theme.textSecondary
                                            font.family: Design.fontText
                                            font.pixelSize: Design.typeBody
                                            font.weight: parent.selected ? Font.DemiBold : Font.Normal
                                            elide: Text.ElideRight
                                        }
                                    }

                                    SettingButton {
                                        visible: choiceRow.modelData.id.startsWith("custom-")
                                        label: root.pendingRemoveId === choiceRow.modelData.id ? "Confirm" : "Remove"
                                        dangerous: true
                                        accessibleName: root.pendingRemoveId === choiceRow.modelData.id ? "Confirm removal of " + choiceRow.modelData.name : "Remove " + choiceRow.modelData.name
                                        onClicked: root.requestRemove(choiceRow.modelData.id)
                                    }
                                }
                            }
                        }
                    }

                    SettingButton {
                        label: "Create custom cue"
                        Layout.alignment: Qt.AlignRight
                        enabled: ConfigService.windowFocusCueCustomPresets.length < 12
                        onClicked: root.createCue()
                    }
                }
            }

            SettingSection {
                Layout.fillWidth: true
                heading: "Color and preview"

                sectionContent: RowLayout {
                    Layout.fillWidth: true
                    spacing: Design.space16

                    ColumnLayout {
                        spacing: Design.space8

                        SettingChoiceRow {
                            Layout.fillWidth: true
                            visible: root.editingId.length > 0
                            title: "Color"
                            choices: ["outline", "wash"]
                            value: root.colorTarget
                            choiceWidth: 76
                            formatChoice: value => value === "outline" ? "Edge" : "Fill"
                            onChoiceSelected: value => root.colorTarget = value
                        }

                        LocalComponents.ColorWheelPicker {
                            Layout.preferredWidth: implicitWidth
                            value: root.editingId ? root.colorTarget === "outline" ? (root.draftOutlineColor || Theme.accent.toString()) : (root.draftWashColor || Theme.windowFocusWashTint.toString()) : (ConfigService.windowFocusCueColor || Theme.accent.toString())
                            showOpacity: root.editingId.length > 0
                            opacityValue: root.colorTarget === "outline" ? root.draftOutlineOpacity : root.draftWash
                            maximumOpacity: root.colorTarget === "outline" ? 1 : 0.35
                            onColorEdited: hex => {
                                if (root.editingId) {
                                    if (root.colorTarget === "outline")
                                        root.draftOutlineColor = hex;
                                    else
                                        root.draftWashColor = hex;
                                } else {
                                    ConfigService.setWindowFocusCueColor(hex);
                                }
                                root.replay();
                            }
                            onOpacityEdited: value => {
                                if (root.colorTarget === "outline")
                                    root.draftOutlineOpacity = value;
                                else
                                    root.draftWash = value;
                                root.replay();
                            }
                        }

                        SettingButton {
                            label: "Theme color"
                            visible: root.editingId ? root.colorTarget === "outline" ? root.draftOutlineColor.length > 0 : root.draftWashColor.length > 0 : ConfigService.windowFocusCueColor.length > 0
                            onClicked: {
                                if (root.editingId) {
                                    if (root.colorTarget === "outline")
                                        root.draftOutlineColor = "";
                                    else
                                        root.draftWashColor = "";
                                } else {
                                    ConfigService.setWindowFocusCueColor("");
                                }
                                root.replay();
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Design.space8

                        Rectangle {
                            id: previewScreen
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: 272
                            Layout.preferredHeight: 128
                            radius: Design.radiusControl
                            color: Theme.fillSubtle
                            border.color: Theme.separator

                            Rectangle {
                                x: Design.space20
                                y: Design.space20
                                width: parent.width * 0.48
                                height: 6
                                radius: 3
                                color: Theme.fillStrong
                            }

                            Rectangle {
                                x: Design.space20
                                y: Design.space24 + Design.space8
                                width: parent.width * 0.30
                                height: 6
                                radius: 3
                                color: Theme.fillElevated
                            }

                            LocalComponents.WindowFocusSpotlight {
                                anchors.fill: parent
                                rectangle: ({
                                        x: Design.space20,
                                        y: Design.space12,
                                        width: previewScreen.width - Design.space20 * 2,
                                        height: previewScreen.height - Design.space24
                                    })
                                strength: ConfigService.windowFocusCueSpotlightStrength
                                duration: root.previewEffect?.duration || Design.windowFocusCueDuration
                                active: root.previewActive && ConfigService.windowFocusCueScope === "spotlight"
                            }

                            LocalComponents.WindowFocusEffect {
                                anchors.fill: parent
                                anchors.margins: ConfigService.windowFocusCueScope === "spotlight" ? Design.space12 : 0
                                effect: root.previewEffect || ({})
                                active: root.previewActive
                            }
                        }

                        SettingChoiceRow {
                            Layout.fillWidth: true
                            title: "Focus area"
                            choices: ["window", "spotlight"]
                            value: ConfigService.windowFocusCueScope
                            choiceWidth: 84
                            formatChoice: value => value === "window" ? "Window" : "Screen"
                            onChoiceSelected: value => {
                                ConfigService.setWindowFocusCueScope(value);
                                root.replay();
                            }
                        }

                        SettingSlider {
                            Layout.fillWidth: true
                            visible: ConfigService.windowFocusCueScope === "spotlight"
                            title: "Surrounding dim"
                            description: ""
                            from: 10
                            to: 65
                            stepSize: 1
                            unit: "%"
                            value: ConfigService.windowFocusCueSpotlightStrength * 100
                            onValueEdited: value => {
                                ConfigService.setWindowFocusCueSpotlightStrength(value / 100);
                                root.replay();
                            }
                        }

                        SettingButton {
                            label: "Preview"
                            Layout.alignment: Qt.AlignRight
                            enabled: Boolean(root.previewEffect)
                            onClicked: root.replay()
                        }
                    }
                }
            }

            ContextRevealColumn {
                id: editor
                Layout.fillWidth: true
                expanded: root.editingId.length > 0
                spacing: 0

                SettingSection {
                    Layout.fillWidth: true
                    heading: "Custom motion"

                    sectionContent: ColumnLayout {
                        spacing: Design.space8

                        SettingTextField {
                            id: nameField
                            Layout.fillWidth: true
                            title: "Name"
                            value: root.draftName
                            onEdited: value => root.draftName = value
                            onSubmitted: value => root.draftName = value
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: root.error.length > 0
                            text: root.error
                            color: Theme.danger
                            font.family: Design.fontText
                            font.pixelSize: Design.typeLabel
                        }

                        SettingChoiceRow {
                            Layout.fillWidth: true
                            title: "Style"
                            choices: ["reveal", "trace", "pulse", "outline", "sweep", "sway"]
                            value: root.draftKind
                            choiceWidth: 62
                            formatChoice: value => value.slice(0, 1).toUpperCase() + value.slice(1)
                            onChoiceSelected: value => {
                                root.draftKind = value;
                                root.replay();
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Design.space12

                            SettingSlider {
                                Layout.fillWidth: true
                                title: "Duration"
                                description: ""
                                from: 350
                                to: 1400
                                stepSize: 10
                                value: root.draftDuration
                                onValueEdited: value => root.draftDuration = value
                            }

                            SettingSlider {
                                Layout.fillWidth: true
                                title: "Outline"
                                description: ""
                                from: 1
                                to: 6
                                stepSize: 1
                                unit: "px"
                                value: root.draftOutline
                                onValueEdited: value => root.draftOutline = value
                            }

                            SettingSlider {
                                Layout.fillWidth: true
                                title: "Spread"
                                description: ""
                                from: 0
                                to: 4
                                stepSize: 1
                                unit: "%"
                                value: root.draftSpread * 100
                                onValueEdited: value => root.draftSpread = value / 100
                            }
                        }

                        SettingButton {
                            Layout.alignment: Qt.AlignRight
                            label: "Save changes"
                            onClicked: root.saveCue()
                        }
                    }
                }
            }
        }
    }
}
