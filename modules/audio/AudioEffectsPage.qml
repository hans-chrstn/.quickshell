import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.components
import qs.components.menus
import qs.components.scrolling
import qs.core
import qs.services.audio
import qs.services.notifications
import "../../services/audio/AudioEffectsPresentationModel.js" as Presentation
import "../../services/audio/EasyEffectsChainModel.js" as ChainModel
import "../../services/audio/EasyEffectsControlModel.js" as ControlModel
import "../../services/audio/EasyEffectsExclusionModel.js" as ExclusionModel

Item {
    id: root

    readonly property string pipeline: AudioPanelService.effectsPipeline
    readonly property string section: AudioPanelService.effectsSection
    property string selectedPluginId: ""
    property string lastQueriedPluginId: ""
    property var lastKnownValues: ({})
    property int fieldPage: 0
    property int selectedBand: 0
    property int availableBandCount: 32
    property string selectedChannel: "left"
    property string selectedOutputPreset: ""
    property string selectedInputPreset: ""
    property bool devicePresetView: false
    property bool addingEffect: false
    property bool outputPickerOpen: false
    property bool confirmRemove: false
    property string catalogQuery: ""
    readonly property var effects: AudioService.effects
    readonly property var control: effects?.control || ({})
    readonly property bool controlReady: control.supported === true && control.ready === true && !effects.busy
    readonly property var sourceCatalog: Array.isArray(control.catalog) && control.catalog.length > 0 ? control.catalog : ChainModel.effectCatalog()
    readonly property var catalog: ChainModel.searchEffects(sourceCatalog, catalogQuery)
    readonly property var exclusions: control.exclusions?.[pipeline] || []
    readonly property var exclusionRows: ExclusionModel.rows(AudioService.nodes, pipeline, exclusions)
    readonly property var outputTargets: AudioService.nodes.filter(node => node.role === "output-device" && node.ready === true)
    readonly property var systemOutputNode: AudioService.nodes.find(node => node.id === AudioService.defaults.output?.id) || null
    readonly property var outputRoute: control.outputRoute || ({
            followDefault: false,
            device: ""
        })
    readonly property var chain: effects?.chains?.[pipeline] || []
    readonly property var selectedPlugin: (Array.isArray(chain) ? chain : []).find(plugin => plugin.id === selectedPluginId) || null
    readonly property var values: effects?.selectedPluginId === selectedPluginId ? effects.selectedPluginValues || ({}) : lastKnownValues
    readonly property bool fieldSelectionCurrent: effects?.selectedPluginId === selectedPluginId && effects?.selectedPluginPage === fieldPage && (selectedPlugin?.pluginId !== "equalizer" && selectedPlugin?.pluginId !== "midside_equalizer" || effects?.selectedPluginBand === selectedBand && effects?.selectedPluginChannel === selectedChannel)
    readonly property var fields: fieldSelectionCurrent ? effects.selectedPluginFields || [] : []
    readonly property int fieldCount: effects?.selectedPluginId === selectedPluginId ? Number(effects.selectedPluginFieldCount) || 0 : 0
    readonly property int fieldPageCount: Math.max(1, Math.ceil(fieldCount / 12))
    readonly property var rows: Presentation.rows(effects, pipeline)
    readonly property string selectedPreset: pipeline === "input" ? selectedInputPreset : selectedOutputPreset
    readonly property bool ready: Presentation.controlsReady(effects)
    readonly property bool enabledEffects: effects?.bypassKnown === true && effects.bypassed !== true

    implicitWidth: 600
    implicitHeight: 300

    function selectPipeline(value) {
        const next = value === "input" ? "input" : "output";
        if (pipeline === next)
            return false;
        AudioPanelService.selectEffectsPipeline(next);
        selectedPluginId = "";
        lastQueriedPluginId = "";
        lastKnownValues = ({});
        fieldPage = 0;
        availableBandCount = 32;
        selectedChannel = "left";
        addingEffect = false;
        outputPickerOpen = false;
        confirmRemove = false;
        selectionSync.restart();
        return true;
    }

    function syncSelection() {
        if (section !== "chain")
            return;
        const currentChain = Array.isArray(chain) ? chain : [];
        if (!currentChain.some(plugin => plugin.id === selectedPluginId)) {
            selectedPluginId = currentChain.length > 0 ? currentChain[0].id : "";
            lastQueriedPluginId = "";
            lastKnownValues = ({});
            fieldPage = 0;
            selectedChannel = currentChain[0]?.pluginId === "midside_equalizer" ? "mid" : "left";
        }
        if (selectedPlugin && ready && lastQueriedPluginId !== selectedPluginId) {
            const result = AudioService.queryEffectsPlugin(selectedPluginId, fieldPage, selectedBand, selectedChannel);
            if (result.accepted)
                lastQueriedPluginId = selectedPluginId;
        }
    }

    function selectPlugin(id) {
        if (selectedPluginId === id && effects.selectedPluginId === id)
            return false;
        if (selectedPluginId !== id) {
            lastKnownValues = ({});
            fieldPage = 0;
            selectedBand = 0;
            availableBandCount = 32;
            selectedChannel = chain.find(plugin => plugin.id === id)?.pluginId === "midside_equalizer" ? "mid" : "left";
        }
        selectedPluginId = id;
        confirmRemove = false;
        if (effects.selectedPluginId !== id)
            lastQueriedPluginId = "";
        selectionSync.restart();
        return true;
    }

    function changeFieldPage(next) {
        const page = Math.max(0, Math.min(fieldPageCount - 1, next));
        if (page === fieldPage)
            return;
        fieldPage = page;
        lastQueriedPluginId = "";
        selectionSync.restart();
    }

    function changeBand(next) {
        const band = Math.max(0, Math.min(availableBandCount - 1, next));
        if (band === selectedBand)
            return;
        selectedBand = band;
        fieldPage = 0;
        lastQueriedPluginId = "";
        selectionSync.restart();
    }

    function changeChannel(next) {
        if (next === selectedChannel)
            return;
        selectedChannel = next;
        fieldPage = 0;
        lastQueriedPluginId = "";
        selectionSync.restart();
    }

    function requestProperty(name, value) {
        if (!ready || !selectedPlugin)
            return false;
        const result = AudioService.setEffectsPluginProperty(selectedPlugin.id, name, value);
        if (!result.accepted)
            NotificationService.showError("Effect could not be changed", result.message, AudioPanelService.targetScreenName, "audio-effect-property", "Sound");
        return result.accepted;
    }

    function requestPreset(targetPipeline, preset) {
        if (!ready)
            return false;
        const result = AudioService.loadEffectsPreset(targetPipeline, preset);
        if (!result.accepted)
            NotificationService.showError("Preset could not be applied", result.message, AudioPanelService.targetScreenName, "audio-effects-preset", "Sound");
        return result.accepted;
    }

    function requestSwitch(name, enabled) {
        const result = AudioService.setEffectsSwitch(name, enabled);
        if (!result.accepted)
            NotificationService.showError("EasyEffects control failed", result.message, AudioPanelService.targetScreenName, "audio-effects-switch", "Sound");
        return result.accepted;
    }

    function requestControl(kind, value, position) {
        let result;
        if (kind === "add-effect")
            result = AudioService.addEffectsPlugin(pipeline, value);
        else if (kind === "remove-effect")
            result = AudioService.removeEffectsPlugin(pipeline, value);
        else if (kind === "move-effect")
            result = AudioService.moveEffectsPlugin(pipeline, value, position);
        else if (kind === "add-exclusion")
            result = AudioService.addEffectsExclusion(pipeline, value);
        else if (kind === "remove-exclusion")
            result = AudioService.removeEffectsExclusion(pipeline, value);
        else
            return false;
        if (!result.accepted)
            NotificationService.showError("EasyEffects change failed", result.message, AudioPanelService.targetScreenName, "audio-effects-control", "Sound");
        return result.accepted;
    }

    function requestOutputRoute(value) {
        const result = AudioService.setEffectsOutputRoute(value);
        if (!result.accepted)
            NotificationService.showError("Output route could not be changed", result.message, AudioPanelService.targetScreenName, "audio-effects-output-route", "Sound");
        return result.accepted;
    }

    function handleEscape() {
        if (section === "presets" && devicePresetView) {
            devicePresetView = false;
            return true;
        }
        if (outputPickerOpen) {
            outputPickerOpen = false;
            return true;
        }
        if (addingEffect) {
            addingEffect = false;
            return true;
        }
        if (confirmRemove) {
            confirmRemove = false;
            return true;
        }
        if (section === "chain")
            return false;
        AudioPanelService.selectEffectsSection("chain");
        selectionSync.restart();
        return true;
    }

    function handleNavigation(key, modifiers) {
        if (key === Qt.Key_Left)
            return selectPipeline("output");
        if (key === Qt.Key_Right)
            return selectPipeline("input");
        if (section === "presets") {
            if (devicePresetView)
                return false;
            if (key === Qt.Key_Up)
                return presetList.moveSelection(-1);
            if (key === Qt.Key_Down)
                return presetList.moveSelection(1);
            if (key === Qt.Key_Home)
                return presetList.selectBoundary(false);
            if (key === Qt.Key_End)
                return presetList.selectBoundary(true);
            if (key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space)
                return presetList.activateSelected();
            return false;
        }
        if (section !== "chain" || addingEffect)
            return false;
        if (key === Qt.Key_Up || key === Qt.Key_Down) {
            const index = chain.findIndex(plugin => plugin.id === selectedPluginId);
            const next = Math.max(0, Math.min(chain.length - 1, index + (key === Qt.Key_Up ? -1 : 1)));
            return next >= 0 && next < chain.length ? selectPlugin(chain[next].id) : false;
        }
        return false;
    }

    onRowsChanged: {
        const selection = Presentation.selectionAfterChange(rows, selectedPreset);
        if (pipeline === "input")
            selectedInputPreset = selection;
        else
            selectedOutputPreset = selection;
    }
    onChainChanged: selectionSync.restart()
    onEffectsChanged: {
        if (["idle", "discovering", "stopped", "unavailable"].includes(effects?.state)) {
            lastQueriedPluginId = "";
            lastKnownValues = ({});
        } else if (effects?.selectedPluginId === selectedPluginId && effects?.busy === false && effects?.state === "ready") {
            lastKnownValues = effects.selectedPluginValues || ({});
            if ((selectedPlugin?.pluginId === "equalizer" || selectedPlugin?.pluginId === "midside_equalizer") && Number.isInteger(effects.selectedPluginValues?.numBands))
                availableBandCount = Math.max(1, Math.min(32, effects.selectedPluginValues.numBands));
        }
        selectionSync.restart();
    }
    onSectionChanged: {
        addingEffect = false;
        outputPickerOpen = false;
        confirmRemove = false;
        selectionSync.restart();
    }
    onPipelineChanged: {
        outputPickerOpen = false;
        selectionSync.restart();
    }

    Timer {
        id: selectionSync
        interval: 0
        onTriggered: root.syncSelection()
    }

    Connections {
        target: EasyEffectsService
        function onResultOccurred(result) {
            if (result?.kind === "preset" && result.accepted) {
                root.lastQueriedPluginId = "";
                selectionSync.restart();
            }
            if (result?.kind === "add-effect" && result.accepted && result.pipeline === root.pipeline) {
                root.addingEffect = false;
                root.selectedPluginId = result.pipeline + ":" + result.instance;
                root.lastQueriedPluginId = "";
                selectionSync.restart();
            }
            if (result?.accepted === false)
                NotificationService.showError("Effects request failed", String(result?.message || "EasyEffects did not confirm the change."), AudioPanelService.targetScreenName, "audio-effects-result", "Sound");
        }
    }

    Connections {
        target: AudioPanelService

        function onEffectsCatalogRequested(open) {
            root.addingEffect = open;
            root.catalogQuery = "";
            if (open)
                Qt.callLater(() => catalogSearch.forceActiveFocus());
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Design.space12
        spacing: Design.space6

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            spacing: Design.space8

            IslandGlyph {
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
                name: "effects"
                glyphColor: Theme.textPrimary
            }
            Text {
                Layout.fillWidth: true
                text: "EasyEffects"
                color: Theme.textPrimary
                font.family: Design.fontText
                font.pixelSize: Design.typeTitle
                font.weight: Font.DemiBold
            }
            Text {
                text: !root.effects.loaded || root.effects.state === "idle" || root.effects.state === "discovering" ? "" : !root.effects.capability?.running ? "Unavailable" : root.enabledEffects ? "On" : "Bypassed"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeLabel
            }
            ToggleSwitch {
                checked: root.enabledEffects
                enabled: root.ready && root.effects.bypassKnown === true
                accessibleName: "EasyEffects processing"
                onToggled: checked => {
                    const result = AudioService.setEffectsBypassed(!checked);
                    if (!result.accepted)
                        NotificationService.showError("Effects could not be changed", result.message, AudioPanelService.targetScreenName, "audio-effects-bypass", "Sound");
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            spacing: Design.space12
            SegmentedPageBar {
                Layout.preferredWidth: 180
                Layout.preferredHeight: 32
                controlHeight: 32
                cornerRadius: Design.radiusControl
                labelPixelSize: Design.typeLabel
                accentColor: Theme.textSecondary
                pages: [
                    {
                        id: "output",
                        label: "Output"
                    },
                    {
                        id: "input",
                        label: "Input"
                    }
                ]
                currentPage: root.pipeline
                onPageSelected: pageId => root.selectPipeline(pageId)
            }
            Item {
                Layout.fillWidth: true
            }
            SegmentedPageBar {
                Layout.preferredWidth: 332
                Layout.preferredHeight: 32
                controlHeight: 32
                cornerRadius: Design.radiusControl
                labelPixelSize: Design.typeLabel
                accentColor: Theme.textSecondary
                pages: [
                    {
                        id: "chain",
                        label: "Chain"
                    },
                    {
                        id: "presets",
                        label: "Presets"
                    },
                    {
                        id: "tools",
                        label: "Tools"
                    },
                    {
                        id: "exclusions",
                        label: "Exclusions"
                    }
                ]
                currentPage: root.section
                onPageSelected: pageId => AudioPanelService.selectEffectsSection(pageId)
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Item {
                anchors.fill: parent
                visible: root.section === "presets"

                SegmentedPageBar {
                    id: presetModeBar
                    anchors.top: parent.top
                    anchors.left: parent.left
                    width: 216
                    height: 40
                    controlHeight: 40
                    cornerRadius: Design.radiusControl
                    labelPixelSize: Design.typeBody
                    accentColor: Theme.textSecondary
                    underlined: true
                    pages: [
                        {
                            id: "library",
                            label: "Library"
                        },
                        {
                            id: "devices",
                            label: "Devices"
                        }
                    ]
                    currentPage: root.devicePresetView ? "devices" : "library"
                    onPageSelected: pageId => root.devicePresetView = pageId === "devices"
                }

                GlyphButton {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    visible: !root.devicePresetView && root.control.autoloadSupported === true
                    glyph: "plus"
                    enabled: root.ready && root.control.autoloadSupported === true
                    accessibleName: "Save current " + root.pipeline + " effect chain as a preset"
                    onActivated: savePresetDialog.openWith("")
                }

                AudioPresetList {
                    id: presetList
                    anchors.top: presetModeBar.bottom
                    anchors.topMargin: Design.space8
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    visible: !root.devicePresetView
                    effects: root.effects
                    pipeline: root.pipeline
                    selectedPreset: root.selectedPreset
                    onSelectionRequested: preset => {
                        if (root.pipeline === "input")
                            root.selectedInputPreset = preset;
                        else
                            root.selectedOutputPreset = preset;
                    }
                    onPresetRequested: (targetPipeline, preset) => root.requestPreset(targetPipeline, preset)
                }

                AudioAutoloadList {
                    anchors.top: presetModeBar.bottom
                    anchors.topMargin: Design.space8
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    visible: root.devicePresetView
                    effects: root.effects
                    pipeline: root.pipeline
                    nodes: AudioService.nodes
                    onAssignRequested: (targetPipeline, preset, device) => {
                        const result = AudioService.setEffectsAutoload(targetPipeline, preset, device);
                        if (!result.accepted)
                            NotificationService.showError("Device preset could not be assigned", result.message, AudioPanelService.targetScreenName, "audio-autoload", "Sound");
                    }
                    onRemoveRequested: (targetPipeline, preset, device, route) => {
                        const result = AudioService.removeEffectsAutoload(targetPipeline, preset, device, route);
                        if (!result.accepted)
                            NotificationService.showError("Device preset could not be removed", result.message, AudioPanelService.targetScreenName, "audio-autoload", "Sound");
                    }
                }
            }

            Flickable {
                id: toolsScroll
                anchors.fill: parent
                visible: root.section === "tools" && !root.outputPickerOpen
                enabled: !root.outputPickerOpen
                opacity: root.outputPickerOpen ? 0 : 1
                clip: true
                contentHeight: toolsColumn.implicitHeight + Design.space12
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: MinimalScrollBar {}

                Behavior on opacity {
                    NumberAnimation {
                        duration: root.outputPickerOpen ? Design.contentRevealDuration * 0.8 : Design.contentRevealDuration
                        easing.type: Easing.OutCubic
                    }
                }

                SmoothScrollBehavior {
                    target: toolsScroll
                    wheelStep: 58
                }

                ColumnLayout {
                    id: toolsColumn
                    x: Design.space12
                    width: parent.width - Design.space24
                    spacing: Design.space8

                    Text {
                        visible: root.pipeline === "output"
                        Layout.fillWidth: true
                        text: "Effects output"
                        color: Theme.textPrimary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                        font.weight: Font.DemiBold
                    }

                    Text {
                        visible: root.pipeline === "output" && root.control.outputRouteSupported !== true
                        Layout.fillWidth: true
                        text: "Update the EasyEffects service to choose its output"
                        color: Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeCaption
                    }

                    Text {
                        visible: root.pipeline === "output" && root.control.outputRouteSupported === true && !root.outputRoute.followDefault && root.systemOutputNode && root.outputRoute.device !== root.systemOutputNode.name
                        Layout.fillWidth: true
                        text: "Effects are playing through another device"
                        color: Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeCaption
                    }

                    AudioEffectsOptionRow {
                        visible: root.pipeline === "output" && root.control.outputRouteSupported === true
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        title: "Follow system output"
                        description: root.systemOutputNode?.displayName || "Use the current default device"
                        checked: root.outputRoute.followDefault === true
                        controlEnabled: root.controlReady
                        onToggled: enabled => {
                            if (enabled)
                                root.requestOutputRoute("default");
                            else if (root.systemOutputNode?.name || root.outputRoute.device.length > 0)
                                root.requestOutputRoute(root.systemOutputNode?.name || root.outputRoute.device);
                        }
                    }

                    Item {
                        visible: root.pipeline === "output" && root.control.outputRouteSupported === true
                        Layout.fillWidth: true
                        Layout.preferredHeight: 42

                        HighlightableSurface {
                            anchors.fill: parent
                            interactive: root.controlReady
                            hoverEnabled: true
                            baseColor: "transparent"
                            cornerRadius: Design.radiusControl
                            accessibleName: "Choose EasyEffects output device"
                            onSurfaceActivated: root.outputPickerOpen = true
                        }
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: Design.space12
                            anchors.right: chooseOutputGlyph.left
                            anchors.rightMargin: Design.space8
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Choose output device"
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                            elide: Text.ElideRight
                        }
                        IslandGlyph {
                            id: chooseOutputGlyph
                            anchors.right: parent.right
                            anchors.rightMargin: Design.space12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 16
                            height: 16
                            name: "chevronRight"
                            glyphColor: Theme.textSecondary
                        }
                    }

                    Rectangle {
                        visible: root.pipeline === "output"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: Theme.separator
                    }

                    AudioEffectsOptionRow {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        title: "Microphone monitoring"
                        description: "Hear the processed microphone through the output"
                        checked: root.effects.monitoring === true
                        controlEnabled: root.ready && root.effects.monitoringKnown === true
                        onToggled: enabled => root.requestSwitch("monitoring", enabled)
                    }

                    AudioEffectsOptionRow {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        title: "Share desktop audio"
                        description: "Expose output audio through EasyEffects' virtual source"
                        checked: root.effects.sharing === true
                        controlEnabled: root.ready && root.effects.sharingKnown === true
                        onToggled: enabled => root.requestSwitch("sharing", enabled)
                    }
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: Design.space12
                anchors.rightMargin: Design.space12
                visible: root.section === "tools" && root.outputPickerOpen
                enabled: root.outputPickerOpen
                opacity: root.outputPickerOpen ? 1 : 0
                spacing: Design.space8

                Behavior on opacity {
                    NumberAnimation {
                        duration: root.outputPickerOpen ? Design.contentRevealDuration : Design.contentRevealDuration * 0.8
                        easing.type: Easing.OutCubic
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 42
                    spacing: Design.space8

                    GlyphButton {
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        glyph: "chevronLeft"
                        accessibleName: "Back to Effects tools"
                        onActivated: root.outputPickerOpen = false
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "Output device"
                        color: Theme.textPrimary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                        font.weight: Font.DemiBold
                    }
                }

                ListView {
                    id: outputDeviceList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: Design.space2
                    model: [
                        {
                            name: "default",
                            label: "System default"
                        }
                    ].concat(root.outputTargets.map(node => ({
                                name: node.name,
                                label: node.displayName
                            })))
                    reuseItems: true
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: MinimalScrollBar {}

                    SmoothScrollBehavior {
                        target: outputDeviceList
                        wheelStep: 58
                    }

                    delegate: Item {
                        required property var modelData
                        width: outputDeviceList.width
                        height: 48

                        HighlightableSurface {
                            anchors.fill: parent
                            selected: modelData.name === "default" ? root.outputRoute.followDefault : !root.outputRoute.followDefault && root.outputRoute.device === modelData.name
                            interactive: root.controlReady
                            hoverEnabled: true
                            baseColor: "transparent"
                            accentColor: Theme.textSecondary
                            cornerRadius: Design.radiusControl
                            accessibleName: "Use " + modelData.label + " for EasyEffects output"
                            onSurfaceActivated: {
                                if (root.requestOutputRoute(modelData.name))
                                    root.outputPickerOpen = false;
                            }
                        }
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: Design.space12
                            anchors.right: parent.right
                            anchors.rightMargin: Design.space12
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: Design.space12
                anchors.rightMargin: Design.space12
                visible: root.section === "exclusions"
                spacing: Design.space8

                Text {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    text: root.pipeline === "input" ? "Recording streams" : "Playback streams"
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                    font.weight: Font.Medium
                }

                Text {
                    Layout.fillWidth: true
                    visible: !root.controlReady && root.control.supported !== true
                    text: "Exclusion editing is unavailable"
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeCaption
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.exclusionRows.length === 0
                    text: AudioService.inventoryLoaded ? "Play audio in an app to add it here" : "Discovering audio streams…"
                    color: Theme.textTertiary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                }

                ListView {
                    id: exclusionList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: root.exclusionRows
                    spacing: Design.space2
                    boundsBehavior: Flickable.StopAtBounds
                    reuseItems: true
                    ScrollBar.vertical: MinimalScrollBar {}

                    SmoothScrollBehavior {
                        target: exclusionList
                        wheelStep: 58
                    }

                    delegate: Item {
                        required property var modelData
                        width: exclusionList.width
                        height: 52

                        Column {
                            anchors.left: parent.left
                            anchors.right: removeExclusion.left
                            anchors.rightMargin: Design.space8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Design.space2

                            Text {
                                width: parent.width
                                text: modelData.label
                                color: Theme.textPrimary
                                font.family: Design.fontText
                                font.pixelSize: Design.typeBody
                                elide: Text.ElideRight
                            }
                            Text {
                                width: parent.width
                                visible: modelData.name !== modelData.label || !modelData.active
                                text: modelData.active ? modelData.name : "Not playing"
                                color: Theme.textTertiary
                                font.family: Design.fontText
                                font.pixelSize: Design.typeCaption
                                elide: Text.ElideRight
                            }
                        }
                        GlyphButton {
                            id: removeExclusion
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: 36
                            height: 36
                            glyph: modelData.excluded ? "close" : "plus"
                            enabled: root.controlReady
                            accessibleName: (modelData.excluded ? "Remove " : "Exclude ") + modelData.label
                            onActivated: root.requestControl(modelData.excluded ? "remove-exclusion" : "add-exclusion", modelData.name, -1)
                        }
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 1
                            color: Theme.separator
                            opacity: 0.56
                        }
                    }
                }
            }

            RowLayout {
                anchors.fill: parent
                visible: root.section === "chain"
                spacing: Design.space12

                ColumnLayout {
                    Layout.fillWidth: root.addingEffect
                    Layout.preferredWidth: root.addingEffect ? root.width - Design.space24 : 218
                    Layout.minimumWidth: 218
                    Layout.maximumWidth: root.addingEffect ? root.width : 218
                    Layout.fillHeight: true
                    spacing: Design.space4

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        visible: root.addingEffect

                        TextInput {
                            id: catalogSearch
                            anchors.fill: parent
                            verticalAlignment: TextInput.AlignVCenter
                            color: Theme.textPrimary
                            selectionColor: Theme.selection
                            selectedTextColor: Theme.envelopeOpaque
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                            text: root.catalogQuery
                            onTextEdited: root.catalogQuery = text
                            Accessible.name: "Search effects"
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: catalogSearch.text.length === 0
                            enabled: false
                            text: "Search " + root.sourceCatalog.length + " effects"
                            color: Theme.textTertiary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                        }

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 1
                            color: catalogSearch.activeFocus ? Theme.focusRing : Theme.separator
                        }
                    }

                    ListView {
                        id: catalogList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        visible: root.addingEffect
                        clip: true
                        model: root.catalog
                        spacing: Design.space2
                        reuseItems: true
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: MinimalScrollBar {}

                        delegate: Item {
                            required property string modelData
                            width: catalogList.width
                            height: 38
                            HighlightableSurface {
                                anchors.fill: parent
                                interactive: true
                                hoverEnabled: true
                                baseColor: "transparent"
                                cornerRadius: Design.radiusControl
                                accessibleName: "Add " + ChainModel.pluginName(modelData) + " effect"
                                onSurfaceActivated: root.requestControl("add-effect", modelData, -1)
                            }
                            Text {
                                anchors.left: parent.left
                                anchors.right: addEffectGlyph.left
                                anchors.leftMargin: Design.space12
                                anchors.rightMargin: Design.space8
                                anchors.verticalCenter: parent.verticalCenter
                                text: ChainModel.pluginName(modelData)
                                color: Theme.textPrimary
                                font.family: Design.fontText
                                font.pixelSize: Design.typeBody
                                elide: Text.ElideRight
                            }
                            IslandGlyph {
                                id: addEffectGlyph
                                anchors.right: parent.right
                                anchors.rightMargin: Design.space12
                                anchors.verticalCenter: parent.verticalCenter
                                width: 16
                                height: 16
                                name: "plus"
                                glyphColor: root.controlReady ? Theme.textSecondary : Theme.textTertiary
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: root.addingEffect && root.catalog.length === 0
                        text: "No matching effects"
                        color: Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                    }

                    ListView {
                        id: chainList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        visible: !root.addingEffect
                        clip: true
                        model: root.chain
                        spacing: Design.space2
                        reuseItems: true
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: MinimalScrollBar {}

                        delegate: Item {
                            id: effectRow
                            required property var modelData
                            required property int index
                            width: chainList.width
                            height: 42

                            HighlightableSurface {
                                anchors.fill: parent
                                selected: root.selectedPluginId === effectRow.modelData.id
                                interactive: true
                                hoverEnabled: true
                                accentColor: Theme.textSecondary
                                baseColor: "transparent"
                                cornerRadius: Design.radiusControl
                                accessibleName: effectRow.modelData.name + " effect"
                                onSurfaceActivated: root.selectPlugin(effectRow.modelData.id)
                            }
                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: Design.space12
                                anchors.verticalCenter: parent.verticalCenter
                                width: 22
                                text: String(effectRow.index + 1).padStart(2, "0")
                                color: Theme.textTertiary
                                font.family: Design.fontMono
                                font.pixelSize: Design.typeCaption
                            }
                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 42
                                anchors.right: parent.right
                                anchors.rightMargin: Design.space8
                                anchors.verticalCenter: parent.verticalCenter
                                text: effectRow.modelData.name
                                color: root.selectedPluginId === effectRow.modelData.id ? Theme.textPrimary : Theme.textSecondary
                                font.family: Design.fontText
                                font.pixelSize: Design.typeBody
                                font.weight: root.selectedPluginId === effectRow.modelData.id ? Font.DemiBold : Font.Normal
                                elide: Text.ElideRight
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        spacing: Design.space6
                        GlyphButton {
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            glyph: root.addingEffect ? "chevronLeft" : "plus"
                            accessibleName: root.addingEffect ? "Back to effects" : "Add effect"
                            onActivated: {
                                root.addingEffect = !root.addingEffect;
                                root.catalogQuery = "";
                                if (root.addingEffect)
                                    catalogSearch.forceActiveFocus();
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.addingEffect ? root.controlReady ? "Choose effect" : "Adding unavailable with this EasyEffects service" : "Add effect"
                            color: Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                            elide: Text.ElideRight
                        }
                    }
                }

                Rectangle {
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    visible: !root.addingEffect
                    color: Theme.separator
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: !root.addingEffect

                    Text {
                        anchors.centerIn: parent
                        visible: root.chain.length === 0
                        text: root.effects.capability?.running ? "No effects in this chain" : "EasyEffects is unavailable"
                        color: Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        visible: root.selectedPlugin !== null
                        spacing: Design.space4

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 40
                            spacing: Design.space8
                            Text {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                text: root.selectedPlugin?.name || ""
                                color: Theme.textPrimary
                                font.family: Design.fontText
                                font.pixelSize: Design.typeTitle
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            ToggleSwitch {
                                checked: root.values.bypass === false
                                enabled: root.ready && root.values.bypass !== undefined
                                accessibleName: (root.selectedPlugin?.name || "Effect") + " enabled"
                                onToggled: checked => root.requestProperty("bypass", !checked)
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 32
                            spacing: Design.space8
                            GlyphButton {
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                glyph: "chevronLeft"
                                glyphRotation: 90
                                enabled: root.controlReady && root.selectedPlugin?.order > 0
                                accessibleName: "Move effect up"
                                onActivated: root.requestControl("move-effect", root.selectedPlugin.instance, root.selectedPlugin.order - 1)
                            }
                            GlyphButton {
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                glyph: "chevronLeft"
                                glyphRotation: -90
                                enabled: root.controlReady && root.selectedPlugin?.order < root.chain.length - 1
                                accessibleName: "Move effect down"
                                onActivated: root.requestControl("move-effect", root.selectedPlugin.instance, root.selectedPlugin.order + 1)
                            }
                            GlyphButton {
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                glyph: "close"
                                enabled: root.controlReady
                                accessibleName: "Remove effect"
                                onActivated: root.confirmRemove = true
                            }
                            Item {
                                Layout.fillWidth: true
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            visible: root.confirmRemove
                            spacing: Design.space8
                            Text {
                                Layout.fillWidth: true
                                text: "Remove " + (root.selectedPlugin?.name || "effect") + "?"
                                color: Theme.textPrimary
                                font.family: Design.fontText
                                font.pixelSize: Design.typeBody
                                elide: Text.ElideRight
                            }
                            HighlightableSurface {
                                Layout.preferredWidth: 56
                                Layout.preferredHeight: 32
                                baseColor: "transparent"
                                accessibleName: "Cancel removal"
                                onSurfaceActivated: root.confirmRemove = false
                                Text {
                                    anchors.centerIn: parent
                                    text: "Cancel"
                                    color: Theme.textSecondary
                                    font.family: Design.fontText
                                    font.pixelSize: Design.typeCaption
                                }
                            }
                            HighlightableSurface {
                                Layout.preferredWidth: 58
                                Layout.preferredHeight: 32
                                baseColor: "transparent"
                                accessibleName: "Confirm effect removal"
                                onSurfaceActivated: {
                                    if (root.requestControl("remove-effect", root.selectedPlugin.instance, -1))
                                        root.confirmRemove = false;
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: "Remove"
                                    color: Theme.danger
                                    font.family: Design.fontText
                                    font.pixelSize: Design.typeCaption
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 32
                            visible: root.selectedPlugin?.pluginId === "equalizer" || root.selectedPlugin?.pluginId === "midside_equalizer"
                            spacing: Design.space4
                            GlyphButton {
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 30
                                glyph: "chevronLeft"
                                enabled: root.selectedBand > 0
                                accessibleName: "Previous equalizer band"
                                onActivated: root.changeBand(root.selectedBand - 1)
                            }
                            Text {
                                text: "Band " + (root.selectedBand + 1)
                                color: Theme.textSecondary
                                font.family: Design.fontText
                                font.pixelSize: Design.typeBody
                            }
                            GlyphButton {
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 30
                                glyph: "chevronLeft"
                                glyphRotation: 180
                                enabled: root.selectedBand < root.availableBandCount - 1
                                accessibleName: "Next equalizer band"
                                onActivated: root.changeBand(root.selectedBand + 1)
                            }
                            Item {
                                Layout.fillWidth: true
                            }
                            Text {
                                text: root.selectedChannel.charAt(0).toUpperCase() + root.selectedChannel.slice(1)
                                color: Theme.textSecondary
                                font.family: Design.fontText
                                font.pixelSize: Design.typeBody
                            }
                            GlyphButton {
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 30
                                glyph: root.selectedChannel === "left" || root.selectedChannel === "mid" ? "chevronRight" : "chevronLeft"
                                accessibleName: "Switch equalizer channel"
                                onActivated: root.changeChannel(root.selectedPlugin?.pluginId === "midside_equalizer" ? root.selectedChannel === "mid" ? "side" : "mid" : root.selectedChannel === "left" ? "right" : "left")
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 30
                            visible: root.fieldPageCount > 1
                            spacing: Design.space4
                            GlyphButton {
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 30
                                glyph: "chevronLeft"
                                enabled: root.fieldPage > 0
                                accessibleName: "Previous effect controls"
                                onActivated: root.changeFieldPage(root.fieldPage - 1)
                            }
                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: (root.fieldPage + 1) + " / " + root.fieldPageCount
                                color: Theme.textSecondary
                                font.family: Design.fontMono
                                font.pixelSize: Design.typeCaption
                            }
                            GlyphButton {
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 30
                                glyph: "chevronLeft"
                                glyphRotation: 180
                                enabled: root.fieldPage < root.fieldPageCount - 1
                                accessibleName: "Next effect controls"
                                onActivated: root.changeFieldPage(root.fieldPage + 1)
                            }
                        }

                        Flickable {
                            id: detailScroll
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            contentWidth: width
                            contentHeight: detailColumn.implicitHeight
                            boundsBehavior: Flickable.StopAtBounds
                            ScrollBar.vertical: MinimalScrollBar {}
                            Column {
                                id: detailColumn
                                width: detailScroll.width - Design.space8
                                spacing: Design.space2
                                Repeater {
                                    model: root.fields
                                    AudioEffectParameterRow {
                                        required property var modelData
                                        width: detailColumn.width
                                        field: modelData
                                        value: root.values[modelData.name]
                                        editingEnabled: root.ready
                                        onEditRequested: (name, value) => root.requestProperty(name, value)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    TextEntryDialog {
        id: savePresetDialog
        title: "Save effect preset"
        message: "Saves the current " + root.pipeline + " chain and all its settings."
        fieldLabel: "Preset name"
        placeholderText: "Studio, Speakers, Voice…"
        maximumLength: 100
        confirmLabel: "Save"
        validator: value => ControlModel.presetName(value).length > 0 ? "" : "Use a name without slashes or a leading dot."
        submitHandler: value => AudioService.saveEffectsPreset(root.pipeline, value)
    }
}
