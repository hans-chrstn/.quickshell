pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../../components/layout/BoundedSplitModel.js" as SplitModel
import "../../core/JsonCopy.js" as JsonCopy
import "../audio/AudioAliasModel.js" as AudioAliasModel
import "../audio/AudioRoutePolicyModel.js" as AudioRoutePolicyModel
import "../audio/AudioSceneModel.js" as AudioSceneModel
import "../audio/AudioSceneRules.js" as AudioSceneRules
import "../audio/AudioAutomationModel.js" as AudioAutomationModel
import "../windows/WindowFocusEffectModel.js" as FocusEffectModel
import "../windows/WindowRulesModel.js" as WindowRulesModel
import "../contexts/WorkspaceContextModel.js" as WorkspaceContextModel

Singleton {
    id: root

    property alias revealDuration: data.revealDuration
    property alias resizeDuration: data.resizeDuration
    property alias contentRevealDuration: data.contentRevealDuration
    property alias attentionExpandDelay: data.attentionExpandDelay
    property alias moduleCloseDuration: data.moduleCloseDuration
    property alias expandDelay: data.expandDelay
    property alias hideDelay: data.hideDelay
    property alias islandWing: data.islandWing
    property alias islandCollapsedWidth: data.islandCollapsedWidth
    property alias islandWidthPercent: data.islandWidthPercent
    property alias islandHeightPercent: data.islandHeightPercent
    property alias islandBodyRadius: data.islandBodyRadius
    property alias topIslandCompactWidth: data.topIslandCompactWidth
    property alias topIslandExpandedScale: data.topIslandExpandedScale
    property alias topIslandCornerRadius: data.topIslandCornerRadius
    property alias topIslandEnterFadeDuration: data.topIslandEnterFadeDuration
    property alias topIslandExitFadeDuration: data.topIslandExitFadeDuration
    property alias topIslandContentFadeDuration: data.topIslandContentFadeDuration
    property alias topIslandHoverLeaveDelay: data.topIslandHoverLeaveDelay
    property alias enableBlur: data.enableBlur
    property alias experimentalFloatingWallpaperSuspension: data.experimentalFloatingWallpaperSuspension
    property alias experimentalPauseWallpaperOnBattery: data.experimentalPauseWallpaperOnBattery
    property alias pauseWallpaperWhenIdle: data.pauseWallpaperWhenIdle
    property alias experimentalDpmsOnIdle: data.experimentalDpmsOnIdle
    property alias wallpaperIdleTimeoutSeconds: data.wallpaperIdleTimeoutSeconds
    property alias wallpaperTransitionsEnabled: data.wallpaperTransitionsEnabled
    property alias wallpaperTransitionDuration: data.wallpaperTransitionDuration
    property alias reduceWallpaperMotion: data.reduceWallpaperMotion
    property alias allowWallpaperOptimization: data.allowWallpaperOptimization
    property alias optimizeWallpaperResolution: data.optimizeWallpaperResolution
    property alias optimizeWallpaperResolutionScale: data.optimizeWallpaperResolutionScale
    property alias optimizeWallpaperResolutionCustom: data.optimizeWallpaperResolutionCustom
    property alias optimizeWallpaperResolutionCustomScale: data.optimizeWallpaperResolutionCustomScale
    property alias optimizeWallpaperFrameRate: data.optimizeWallpaperFrameRate
    property alias optimizeWallpaperFrameRateLimit: data.optimizeWallpaperFrameRateLimit
    property alias optimizeWallpaperFrameRateCustom: data.optimizeWallpaperFrameRateCustom
    property alias optimizeWallpaperFrameRateCustomLimit: data.optimizeWallpaperFrameRateCustomLimit
    property alias optimizeWallpaperBitRate: data.optimizeWallpaperBitRate
    property alias optimizeWallpaperBitRateLimit: data.optimizeWallpaperBitRateLimit
    property alias optimizeWallpaperBitRateCustom: data.optimizeWallpaperBitRateCustom
    property alias optimizeWallpaperBitRateCustomLimit: data.optimizeWallpaperBitRateCustomLimit
    property alias automaticWallpaperCacheCleanup: data.automaticWallpaperCacheCleanup
    property alias adaptiveLifecycleEnabled: data.adaptiveLifecycleEnabled
    property alias lifecycleInactiveBudgetUnits: data.lifecycleInactiveBudgetUnits
    property alias audioVolumeStepPercent: data.audioVolumeStepPercent
    property alias audioOutputMaximumPercent: data.audioOutputMaximumPercent
    property alias audioInputMaximumPercent: data.audioInputMaximumPercent
    property alias audioMuteAtZero: data.audioMuteAtZero
    property alias audioRestoreOnUnmute: data.audioRestoreOnUnmute
    property alias audioDeviceAliases: data.audioDeviceAliases
    property alias audioRoutePolicies: data.audioRoutePolicies
    property alias audioScenes: data.audioScenes
    property alias audioSceneRules: data.audioSceneRules
    property alias audioAutomationRules: data.audioAutomationRules
    property alias launcherCommandPrefix: data.launcherCommandPrefix
    property alias launcherWebPrefix: data.launcherWebPrefix
    property alias launcherWebSearchUrl: data.launcherWebSearchUrl
    property alias windowFocusCuePresetId: data.windowFocusCuePresetId
    property alias windowFocusCueCustomPresets: data.windowFocusCueCustomPresets
    property alias windowFocusCueColor: data.windowFocusCueColor
    property alias windowFocusCueScope: data.windowFocusCueScope
    property alias windowFocusCueSpotlightStrength: data.windowFocusCueSpotlightStrength
    property alias workspaceContexts: data.workspaceContexts
    property alias windowRules: data.windowRules
    property alias privacyIndicatorEnabled: data.privacyIndicatorEnabled
    property alias performanceOverlayEnabled: data.performanceOverlayEnabled
    property alias performanceOverlayScreen: data.performanceOverlayScreen
    property alias performanceOverlayMode: data.performanceOverlayMode
    property alias performanceOverlayTargetApp: data.performanceOverlayTargetApp
    property alias performanceOverlayPositionX: data.performanceOverlayPositionX
    property alias performanceOverlayPositionY: data.performanceOverlayPositionY
    property alias performanceOverlayPositionLocked: data.performanceOverlayPositionLocked
    property alias performanceOverlayWidth: data.performanceOverlayWidth
    property alias performanceOverlayGraphHeight: data.performanceOverlayGraphHeight
    property alias performanceOverlayShowCpu: data.performanceOverlayShowCpu
    property alias performanceOverlayShowMemory: data.performanceOverlayShowMemory
    property alias performanceOverlayShowSystemReference: data.performanceOverlayShowSystemReference
    property alias performanceOverlayShowShellFps: data.performanceOverlayShowShellFps
    property alias performanceOverlayShowFrameTime: data.performanceOverlayShowFrameTime
    property alias performanceOverlayShowAppFps: data.performanceOverlayShowAppFps
    property alias performanceOverlayShowPresentInterval: data.performanceOverlayShowPresentInterval
    property alias performanceOverlaySampleIntervalMs: data.performanceOverlaySampleIntervalMs
    property alias performanceOverlayFadeWhenIdle: data.performanceOverlayFadeWhenIdle
    property alias performanceOverlayIdleDelayMs: data.performanceOverlayIdleDelayMs
    property alias performanceOverlayTextColor: data.performanceOverlayTextColor
    property alias performanceOverlayTextScale: data.performanceOverlayTextScale
    property alias performanceOverlayBackdropOpacity: data.performanceOverlayBackdropOpacity
    property alias performanceOverlayTextOutline: data.performanceOverlayTextOutline
    property alias performanceOverlayTextWeight: data.performanceOverlayTextWeight
    property alias navidromeEnabled: data.navidromeEnabled
    property alias navidromeRememberPassword: data.navidromeRememberPassword
    property alias navidromeUrl: data.navidromeUrl
    property alias navidromeUsername: data.navidromeUsername
    property alias wallpaperDirectories: data.wallpaperDirectories
    property alias editorHorizontalSplitWeights: data.editorHorizontalSplitWeights
    property alias editorVerticalSplitWeights: data.editorVerticalSplitWeights

    property bool loaded: false
    property string error: ""
    property bool awaitingLegacyConfig: false
    property bool legacyConfigResolved: false
    property bool legacyConfigValid: false
    property string legacyConfigText: ""
    property bool migratingLegacyConfig: false
    property bool durableWriteSucceeded: false
    readonly property string stateDirectory: {
        const configured = Quickshell.env("XDG_STATE_HOME") || "";
        return configured.startsWith("/") ? configured : (Quickshell.env("HOME") || "") + "/.local/state";
    }
    readonly property string stableSettingsPath: stateDirectory + "/inspire/settings.json"
    readonly property int currentSchemaVersion: 13

    readonly property var settingSchema: ({
            revealDuration: {
                type: "int",
                minimum: 120,
                maximum: 600
            },
            resizeDuration: {
                type: "int",
                minimum: 200,
                maximum: 900
            },
            contentRevealDuration: {
                type: "int",
                minimum: 80,
                maximum: 400
            },
            attentionExpandDelay: {
                type: "int",
                minimum: 0,
                maximum: 500
            },
            moduleCloseDuration: {
                type: "int",
                minimum: 180,
                maximum: 800
            },
            expandDelay: {
                type: "int",
                minimum: 0,
                maximum: 1000
            },
            hideDelay: {
                type: "int",
                minimum: 300,
                maximum: 3000
            },
            islandWing: {
                type: "int",
                minimum: 0,
                maximum: 40
            },
            islandCollapsedWidth: {
                type: "int",
                minimum: 100,
                maximum: 300
            },
            islandWidthPercent: {
                type: "int",
                minimum: 90,
                maximum: 125
            },
            islandHeightPercent: {
                type: "int",
                minimum: 90,
                maximum: 125
            },
            islandBodyRadius: {
                type: "int",
                minimum: 0,
                maximum: 40
            },
            topIslandCompactWidth: {
                type: "int",
                minimum: 260,
                maximum: 420
            },
            topIslandExpandedScale: {
                type: "int",
                minimum: 85,
                maximum: 115
            },
            topIslandCornerRadius: {
                type: "int",
                minimum: 16,
                maximum: 40
            },
            topIslandEnterFadeDuration: {
                type: "int",
                minimum: 150,
                maximum: 600
            },
            topIslandExitFadeDuration: {
                type: "int",
                minimum: 180,
                maximum: 700
            },
            topIslandContentFadeDuration: {
                type: "int",
                minimum: 100,
                maximum: 400
            },
            topIslandHoverLeaveDelay: {
                type: "int",
                minimum: 300,
                maximum: 1500
            },
            enableBlur: {
                type: "bool"
            },
            experimentalFloatingWallpaperSuspension: {
                type: "bool"
            },
            experimentalPauseWallpaperOnBattery: {
                type: "bool"
            },
            pauseWallpaperWhenIdle: {
                type: "bool"
            },
            experimentalDpmsOnIdle: {
                type: "bool"
            },
            wallpaperIdleTimeoutSeconds: {
                type: "int",
                minimum: 60,
                maximum: 7200
            },
            wallpaperTransitionsEnabled: {
                type: "bool"
            },
            wallpaperTransitionDuration: {
                type: "int",
                minimum: 120,
                maximum: 800
            },
            reduceWallpaperMotion: {
                type: "bool"
            },
            allowWallpaperOptimization: {
                type: "bool"
            },
            optimizeWallpaperResolution: {
                type: "bool"
            },
            optimizeWallpaperResolutionScale: {
                type: "enum",
                values: [0.5, 1, 1.5],
                defaultValue: 1
            },
            optimizeWallpaperResolutionCustom: {
                type: "bool"
            },
            optimizeWallpaperResolutionCustomScale: {
                type: "real",
                minimum: 0.5,
                maximum: 4
            },
            optimizeWallpaperFrameRate: {
                type: "bool"
            },
            optimizeWallpaperFrameRateLimit: {
                type: "enum",
                values: [15, 24, 30],
                defaultValue: 30
            },
            optimizeWallpaperFrameRateCustom: {
                type: "bool"
            },
            optimizeWallpaperFrameRateCustomLimit: {
                type: "real",
                minimum: 1,
                maximum: 240
            },
            optimizeWallpaperBitRate: {
                type: "bool"
            },
            optimizeWallpaperBitRateLimit: {
                type: "enum",
                values: [4, 8, 12],
                defaultValue: 12
            },
            optimizeWallpaperBitRateCustom: {
                type: "bool"
            },
            optimizeWallpaperBitRateCustomLimit: {
                type: "real",
                minimum: 0.5,
                maximum: 500
            },
            automaticWallpaperCacheCleanup: {
                type: "bool"
            },
            adaptiveLifecycleEnabled: {
                type: "bool"
            },
            lifecycleInactiveBudgetUnits: {
                type: "enum",
                values: [0, 60, 100, 120, 180],
                defaultValue: 100
            },
            audioVolumeStepPercent: {
                type: "int",
                minimum: 1,
                maximum: 20
            },
            audioOutputMaximumPercent: {
                type: "int",
                minimum: 100,
                maximum: 150
            },
            audioInputMaximumPercent: {
                type: "int",
                minimum: 100,
                maximum: 150
            },
            audioMuteAtZero: {
                type: "bool"
            },
            audioRestoreOnUnmute: {
                type: "bool"
            },
            navidromeEnabled: {
                type: "bool"
            },
            navidromeRememberPassword: {
                type: "bool"
            },
            navidromeUrl: {
                type: "string",
                maximumLength: 512
            },
            navidromeUsername: {
                type: "string",
                maximumLength: 128
            },
            launcherCommandPrefix: {
                type: "string",
                maximumLength: 8
            },
            launcherWebPrefix: {
                type: "string",
                maximumLength: 8
            },
            launcherWebSearchUrl: {
                type: "string",
                maximumLength: 512
            },
            privacyIndicatorEnabled: {
                type: "bool"
            },
            performanceOverlayEnabled: {
                type: "bool"
            },
            performanceOverlayScreen: {
                type: "string",
                maximumLength: 64
            },
            performanceOverlayMode: {
                type: "string",
                maximumLength: 16
            },
            performanceOverlayTargetApp: {
                type: "string",
                maximumLength: 120
            },
            performanceOverlayPositionX: {
                type: "real",
                minimum: 0,
                maximum: 1
            },
            performanceOverlayPositionY: {
                type: "real",
                minimum: 0,
                maximum: 1
            },
            performanceOverlayPositionLocked: {
                type: "bool"
            },
            performanceOverlayWidth: {
                type: "int",
                minimum: 240,
                maximum: 520
            },
            performanceOverlayGraphHeight: {
                type: "int",
                minimum: 40,
                maximum: 120
            },
            performanceOverlayShowCpu: {
                type: "bool"
            },
            performanceOverlayShowMemory: {
                type: "bool"
            },
            performanceOverlayShowSystemReference: {
                type: "bool"
            },
            performanceOverlayShowShellFps: {
                type: "bool"
            },
            performanceOverlayShowFrameTime: {
                type: "bool"
            },
            performanceOverlayShowAppFps: {
                type: "bool"
            },
            performanceOverlayShowPresentInterval: {
                type: "bool"
            },
            performanceOverlaySampleIntervalMs: {
                type: "int",
                minimum: 1000,
                maximum: 10000
            },
            performanceOverlayFadeWhenIdle: {
                type: "bool"
            },
            performanceOverlayIdleDelayMs: {
                type: "int",
                minimum: 2000,
                maximum: 15000
            },
            performanceOverlayTextColor: {
                type: "string",
                maximumLength: 7
            },
            performanceOverlayTextScale: {
                type: "real",
                minimum: 0.8,
                maximum: 1.6
            },
            performanceOverlayBackdropOpacity: {
                type: "real",
                minimum: 0,
                maximum: 0.6
            },
            performanceOverlayTextOutline: {
                type: "bool"
            },
            performanceOverlayTextWeight: {
                type: "string",
                maximumLength: 8
            }
        })

    function normalizedSetting(key, value) {
        const definition = settingSchema[key];
        if (!definition)
            return undefined;
        if (definition.type === "bool") {
            if (typeof value === "string")
                return value.trim().toLowerCase() === "true";
            return Boolean(value);
        }
        if (definition.type === "string")
            return String(value ?? "").slice(0, definition.maximumLength).replace(/[\x00-\x1f]/g, "");
        if (definition.type === "enum") {
            const numeric = Number(value);
            return definition.values.indexOf(numeric) >= 0 ? numeric : definition.defaultValue;
        }
        const numeric = Number(value);
        if (!Number.isFinite(numeric))
            return data[key];
        if (definition.type === "real")
            return Math.max(definition.minimum, Math.min(definition.maximum, numeric));
        return Math.round(Math.max(definition.minimum, Math.min(definition.maximum, numeric)));
    }

    function setSetting(key, value) {
        const definition = settingSchema[key];
        if (definition?.type === "enum" && definition.values.indexOf(Number(value)) < 0)
            return false;
        const normalized = normalizedSetting(key, value);
        if (normalized === undefined)
            return false;
        if (key === "launcherCommandPrefix" || key === "launcherWebPrefix") {
            if (!normalized.trim() || /\s/.test(normalized))
                return false;
            if (normalized === (key === "launcherCommandPrefix" ? launcherWebPrefix : launcherCommandPrefix))
                return false;
        }
        if (key === "launcherWebSearchUrl" && !/^https:\/\/[^\s]+\{query\}[^\s]*$/i.test(normalized))
            return false;
        if (data[key] === normalized)
            return true;
        data[key] = normalized;
        markDirty();
        return true;
    }

    function setSettings(values) {
        let changed = false;
        for (const key in values || {}) {
            const normalized = normalizedSetting(key, values[key]);
            if (normalized === undefined || data[key] === normalized)
                continue;
            data[key] = normalized;
            changed = true;
        }
        if (changed)
            markDirty();
    }

    function normalizedDirectories(values) {
        const result = [];
        const seen = ({});
        for (let raw of values || []) {
            let path = String(raw || "").trim();
            if (path.startsWith("file://"))
                path = decodeURIComponent(path.slice(7));
            path = path.replace(/\/+$/, "") || "/";
            if (path.length === 0 || seen[path])
                continue;
            seen[path] = true;
            result.push(path);
        }
        return result;
    }

    function setWallpaperDirectories(values) {
        const normalized = normalizedDirectories(values);
        if (JSON.stringify(normalized) === JSON.stringify(wallpaperDirectories))
            return;
        wallpaperDirectories = normalized;
        markDirty();
    }

    function normalizedSplitWeights(values, count, fallback) {
        if (!Array.isArray(values) || values.length !== count)
            return fallback.slice();
        return SplitModel.normalizedWeights(values, count);
    }

    function setEditorLayoutPreferences(horizontal, vertical) {
        const nextHorizontal = normalizedSplitWeights(horizontal, 3, [0.7 / 7.5, 6 / 7.5, 0.8 / 7.5]);
        const nextVertical = normalizedSplitWeights(vertical, 2, [0.8, 0.2]);
        if (JSON.stringify(nextHorizontal) === JSON.stringify(editorHorizontalSplitWeights) && JSON.stringify(nextVertical) === JSON.stringify(editorVerticalSplitWeights))
            return true;
        editorHorizontalSplitWeights = nextHorizontal;
        editorVerticalSplitWeights = nextVertical;
        markDirty();
        return true;
    }

    function setAudioDeviceAliases(values) {
        const normalized = AudioAliasModel.normalizedAliases(values);
        if (JSON.stringify(normalized) === JSON.stringify(audioDeviceAliases))
            return true;
        audioDeviceAliases = normalized;
        markDirty();
        return true;
    }

    function setAudioRoutePolicies(values) {
        const normalized = AudioRoutePolicyModel.normalizedPolicies(values);
        if (JSON.stringify(normalized) === JSON.stringify(audioRoutePolicies))
            return true;
        audioRoutePolicies = normalized;
        markDirty();
        return true;
    }

    function setAudioScenes(values) {
        const normalized = AudioSceneModel.normalizedScenes(values);
        if (JSON.stringify(normalized) === JSON.stringify(audioScenes))
            return true;
        const previousScenes = audioScenes;
        const previousRules = audioSceneRules;
        const previousAutomations = audioAutomationRules;
        audioScenes = normalized;
        audioSceneRules = AudioSceneRules.normalized(audioSceneRules, normalized);
        audioAutomationRules = AudioAutomationModel.normalizedRules(audioAutomationRules, normalized);
        if (persistSceneState())
            return true;
        audioScenes = previousScenes;
        audioSceneRules = previousRules;
        audioAutomationRules = previousAutomations;
        return false;
    }

    function setAudioSceneRules(values) {
        const normalized = AudioSceneRules.normalized(values, audioScenes);
        if (JSON.stringify(normalized) === JSON.stringify(audioSceneRules))
            return true;
        const previousRules = audioSceneRules;
        audioSceneRules = normalized;
        if (persistSceneState())
            return true;
        audioSceneRules = previousRules;
        return false;
    }

    function setAudioAutomationRules(values) {
        const normalized = AudioAutomationModel.normalizedRules(values, audioScenes);
        if (JSON.stringify(normalized) === JSON.stringify(audioAutomationRules))
            return true;
        const previousRules = audioAutomationRules;
        audioAutomationRules = normalized;
        if (persistSceneState())
            return true;
        audioAutomationRules = previousRules;
        return false;
    }

    function setWindowFocusCuePreset(id) {
        const requested = String(id || "");
        if (!FocusEffectModel.validId(requested, windowFocusCueCustomPresets))
            return false;
        if (windowFocusCuePresetId === requested)
            return true;
        windowFocusCuePresetId = requested;
        markDirty();
        return true;
    }

    function setWindowFocusCueCustomPresets(values) {
        const normalized = FocusEffectModel.normalizedCustoms(values);
        if (JSON.stringify(normalized) === JSON.stringify(windowFocusCueCustomPresets))
            return true;
        windowFocusCueCustomPresets = normalized;
        if (!FocusEffectModel.validId(windowFocusCuePresetId, normalized))
            windowFocusCuePresetId = "reveal";
        markDirty();
        return true;
    }

    function setWindowFocusCueColor(value) {
        const normalized = FocusEffectModel.normalizedColor(value);
        if (value && !normalized)
            return false;
        if (windowFocusCueColor === normalized)
            return true;
        windowFocusCueColor = normalized;
        markDirty();
        return true;
    }

    function setWindowFocusCueScope(value) {
        if (value !== "window" && value !== "spotlight")
            return false;
        if (windowFocusCueScope === value)
            return true;
        windowFocusCueScope = value;
        markDirty();
        return true;
    }

    function setWindowFocusCueSpotlightStrength(value) {
        const number = Number(value);
        if (!Number.isFinite(number) || number < 0.1 || number > 0.65)
            return false;
        const rounded = Math.round(number * 100) / 100;
        if (windowFocusCueSpotlightStrength === rounded)
            return true;
        windowFocusCueSpotlightStrength = rounded;
        markDirty();
        return true;
    }

    function setWorkspaceContexts(values) {
        const normalized = WorkspaceContextModel.normalizedContexts(values);
        if (JSON.stringify(normalized) === JSON.stringify(workspaceContexts))
            return true;
        workspaceContexts = normalized;
        markDirty();
        return true;
    }

    function setWindowRules(values) {
        const normalized = WindowRulesModel.normalizedRules(values);
        if (JSON.stringify(normalized) === JSON.stringify(windowRules))
            return true;
        windowRules = normalized;
        markDirty();
        return true;
    }

    function persistSceneState() {
        if (!loaded)
            return false;
        saveTimer.stop();
        durableWriteSucceeded = false;
        configFile.blockWrites = true;
        configFile.writeAdapter();
        configFile.blockWrites = false;
        return durableWriteSucceeded;
    }

    function finishMissingConfig() {
        if (!awaitingLegacyConfig || !legacyConfigResolved)
            return;
        awaitingLegacyConfig = false;
        if (!legacyConfigValid) {
            loaded = true;
            error = "";
            return;
        }
        migratingLegacyConfig = true;
        Qt.callLater(() => configFile.setText(root.legacyConfigText));
    }

    function snapshot() {
        const settings = ({});
        for (const key in settingSchema)
            settings[key] = data[key];
        return {
            loaded: loaded,
            schemaVersion: data.schemaVersion,
            settings: settings,
            wallpaperDirectories: JsonCopy.value(wallpaperDirectories),
            editorLayout: {
                horizontalWeights: JsonCopy.value(editorHorizontalSplitWeights),
                verticalWeights: JsonCopy.value(editorVerticalSplitWeights)
            },
            audioDeviceAliases: JsonCopy.value(audioDeviceAliases),
            audioRoutePolicies: JsonCopy.value(audioRoutePolicies),
            audioScenes: JsonCopy.value(audioScenes),
            audioSceneRules: JsonCopy.value(audioSceneRules),
            audioAutomationRules: JsonCopy.value(audioAutomationRules),
            windowFocusCuePresetId: windowFocusCuePresetId,
            windowFocusCueCustomPresets: JsonCopy.value(windowFocusCueCustomPresets),
            windowFocusCueColor: windowFocusCueColor,
            windowFocusCueScope: windowFocusCueScope,
            windowFocusCueSpotlightStrength: windowFocusCueSpotlightStrength,
            workspaceContexts: JsonCopy.value(workspaceContexts),
            windowRules: JsonCopy.value(windowRules),
            error: error
        };
    }

    function markDirty() {
        if (loaded)
            saveTimer.restart();
    }

    function persistedValue(value) {
        try {
            return JSON.parse(JSON.stringify(value));
        } catch (exception) {
            return null;
        }
    }

    function validateLoadedData() {
        let changed = false;
        const loadedVersion = Math.max(1, Number(data.schemaVersion) || 1);
        if (loadedVersion < 2) {
            if (!data.optimizeWallpaperFrameRate) {
                data.optimizeWallpaperFrameRate = true;
                data.optimizeWallpaperFrameRateCustom = true;
                data.optimizeWallpaperFrameRateCustomLimit = 240;
            }
            if (!data.optimizeWallpaperBitRate) {
                data.optimizeWallpaperBitRate = true;
                data.optimizeWallpaperBitRateCustom = true;
                data.optimizeWallpaperBitRateCustomLimit = 500;
            }
            data.schemaVersion = 2;
            changed = true;
        }
        if (loadedVersion < 3) {
            data.schemaVersion = 3;
            changed = true;
        }
        if (loadedVersion < 4) {
            data.schemaVersion = 4;
            changed = true;
        }
        if (loadedVersion < 5) {
            data.schemaVersion = 5;
            changed = true;
        }
        if (loadedVersion < 6) {
            data.schemaVersion = 6;
            changed = true;
        }
        if (loadedVersion < 7) {
            data.schemaVersion = 7;
            changed = true;
        }
        if (loadedVersion < 8) {
            data.schemaVersion = 8;
            changed = true;
        }
        if (loadedVersion < 9) {
            data.schemaVersion = 9;
            changed = true;
        }
        if (loadedVersion < 10) {
            data.schemaVersion = 10;
            changed = true;
        }
        if (loadedVersion < 11) {
            data.schemaVersion = 11;
            changed = true;
        }
        if (loadedVersion < 12) {
            data.schemaVersion = 12;
            changed = true;
        }
        for (const key in settingSchema) {
            const normalized = normalizedSetting(key, data[key]);
            if (data[key] !== normalized) {
                data[key] = normalized;
                changed = true;
            }
        }
        const directories = normalizedDirectories(persistedValue(wallpaperDirectories));
        if (JSON.stringify(directories) !== JSON.stringify(wallpaperDirectories))
            changed = true;
        wallpaperDirectories = directories;
        const horizontalWeights = normalizedSplitWeights(persistedValue(editorHorizontalSplitWeights), 3, [0.7 / 7.5, 6 / 7.5, 0.8 / 7.5]);
        const verticalWeights = normalizedSplitWeights(persistedValue(editorVerticalSplitWeights), 2, [0.8, 0.2]);
        if (JSON.stringify(horizontalWeights) !== JSON.stringify(editorHorizontalSplitWeights))
            changed = true;
        editorHorizontalSplitWeights = horizontalWeights;
        if (JSON.stringify(verticalWeights) !== JSON.stringify(editorVerticalSplitWeights))
            changed = true;
        editorVerticalSplitWeights = verticalWeights;
        const aliases = AudioAliasModel.normalizedAliases(persistedValue(audioDeviceAliases));
        if (JSON.stringify(aliases) !== JSON.stringify(audioDeviceAliases))
            changed = true;
        audioDeviceAliases = aliases;
        const routePolicies = AudioRoutePolicyModel.normalizedPolicies(persistedValue(audioRoutePolicies));
        if (JSON.stringify(routePolicies) !== JSON.stringify(audioRoutePolicies))
            changed = true;
        audioRoutePolicies = routePolicies;
        const scenes = AudioSceneModel.normalizedScenes(persistedValue(audioScenes));
        if (JSON.stringify(scenes) !== JSON.stringify(audioScenes))
            changed = true;
        audioScenes = scenes;
        const sceneRules = AudioSceneRules.normalized(persistedValue(audioSceneRules), scenes);
        if (JSON.stringify(sceneRules) !== JSON.stringify(audioSceneRules))
            changed = true;
        audioSceneRules = sceneRules;
        const automationRules = AudioAutomationModel.normalizedRules(persistedValue(audioAutomationRules), scenes);
        if (JSON.stringify(automationRules) !== JSON.stringify(audioAutomationRules))
            changed = true;
        audioAutomationRules = automationRules;
        const customFocusCues = FocusEffectModel.normalizedCustoms(persistedValue(windowFocusCueCustomPresets));
        if (JSON.stringify(customFocusCues) !== JSON.stringify(windowFocusCueCustomPresets))
            changed = true;
        windowFocusCueCustomPresets = customFocusCues;
        if (!FocusEffectModel.validId(windowFocusCuePresetId, customFocusCues)) {
            windowFocusCuePresetId = "reveal";
            changed = true;
        }
        const focusColor = FocusEffectModel.normalizedColor(windowFocusCueColor);
        if (focusColor !== windowFocusCueColor) {
            windowFocusCueColor = focusColor;
            changed = true;
        }
        if (windowFocusCueScope !== "window" && windowFocusCueScope !== "spotlight") {
            windowFocusCueScope = "window";
            changed = true;
        }
        if (!Number.isFinite(windowFocusCueSpotlightStrength) || windowFocusCueSpotlightStrength < 0.1 || windowFocusCueSpotlightStrength > 0.65) {
            windowFocusCueSpotlightStrength = 0.42;
            changed = true;
        }
        const normalizedContexts = WorkspaceContextModel.normalizedContexts(persistedValue(workspaceContexts));
        if (JSON.stringify(normalizedContexts) !== JSON.stringify(workspaceContexts)) {
            workspaceContexts = normalizedContexts;
            changed = true;
        }
        const normalizedRules = WindowRulesModel.normalizedRules(persistedValue(windowRules));
        if (JSON.stringify(normalizedRules) !== JSON.stringify(windowRules)) {
            windowRules = normalizedRules;
            changed = true;
        }
        return changed;
    }

    Timer {
        id: saveTimer
        interval: 180
        onTriggered: configFile.writeAdapter()
    }

    Timer {
        id: reloadTimer
        interval: 60
        onTriggered: configFile.reload()
    }

    FileView {
        id: configFile
        path: root.stableSettingsPath
        watchChanges: true
        printErrors: false
        onAdapterUpdated: if (root.loaded)
            saveTimer.restart()
        onFileChanged: reloadTimer.restart()
        onLoaded: {
            root.loaded = false;
            try {
                JSON.parse(text());
                root.error = "";
                const changed = root.validateLoadedData();
                root.loaded = true;
                if (changed)
                    root.markDirty();
            } catch (exception) {
                root.loaded = true;
                root.error = "Configuration JSON is invalid; defaults are active";
            }
        }
        onSaved: {
            root.durableWriteSucceeded = true;
            if (root.migratingLegacyConfig) {
                root.migratingLegacyConfig = false;
                root.error = "";
                const changed = root.validateLoadedData();
                root.loaded = true;
                if (changed)
                    root.markDirty();
            }
        }
        onSaveFailed: {
            root.durableWriteSucceeded = false;
            root.error = "Configuration could not be saved.";
            if (root.migratingLegacyConfig) {
                root.migratingLegacyConfig = false;
                root.loaded = true;
            }
        }
        onLoadFailed: failure => {
            if (failure === FileViewError.FileNotFound) {
                root.awaitingLegacyConfig = true;
                root.finishMissingConfig();
            } else {
                root.loaded = true;
                root.error = "Configuration could not be loaded; defaults are active";
            }
        }

        JsonAdapter {
            id: data
            property int schemaVersion: 12
            property int revealDuration: 300
            property int resizeDuration: 520
            property int contentRevealDuration: 180
            property int attentionExpandDelay: 170
            property int moduleCloseDuration: 440
            property int expandDelay: 420
            property int hideDelay: 1200
            property int islandWing: 16
            property int islandCollapsedWidth: 220
            property int islandWidthPercent: 100
            property int islandHeightPercent: 100
            property int islandBodyRadius: 20
            property int topIslandCompactWidth: 320
            property int topIslandExpandedScale: 100
            property int topIslandCornerRadius: 27
            property int topIslandEnterFadeDuration: 310
            property int topIslandExitFadeDuration: 480
            property int topIslandContentFadeDuration: 210
            property int topIslandHoverLeaveDelay: 650
            property bool enableBlur: true
            property bool experimentalFloatingWallpaperSuspension: false
            property bool experimentalPauseWallpaperOnBattery: false
            property bool pauseWallpaperWhenIdle: true
            property bool experimentalDpmsOnIdle: false
            property int wallpaperIdleTimeoutSeconds: 300
            property bool wallpaperTransitionsEnabled: true
            property int wallpaperTransitionDuration: 420
            property bool reduceWallpaperMotion: false
            property bool allowWallpaperOptimization: true
            property bool optimizeWallpaperResolution: true
            property real optimizeWallpaperResolutionScale: 1
            property bool optimizeWallpaperResolutionCustom: false
            property real optimizeWallpaperResolutionCustomScale: 1
            property bool optimizeWallpaperFrameRate: true
            property int optimizeWallpaperFrameRateLimit: 30
            property bool optimizeWallpaperFrameRateCustom: false
            property real optimizeWallpaperFrameRateCustomLimit: 30
            property bool optimizeWallpaperBitRate: true
            property int optimizeWallpaperBitRateLimit: 12
            property bool optimizeWallpaperBitRateCustom: false
            property real optimizeWallpaperBitRateCustomLimit: 12
            property bool automaticWallpaperCacheCleanup: false
            property bool adaptiveLifecycleEnabled: true
            property int lifecycleInactiveBudgetUnits: 100
            property int audioVolumeStepPercent: 5
            property int audioOutputMaximumPercent: 100
            property int audioInputMaximumPercent: 100
            property bool audioMuteAtZero: true
            property bool audioRestoreOnUnmute: true
            property var audioDeviceAliases: ({})
            property var audioRoutePolicies: ({})
            property var audioScenes: []
            property var audioSceneRules: []
            property var audioAutomationRules: []
            property string launcherCommandPrefix: ">"
            property string launcherWebPrefix: "?b"
            property string launcherWebSearchUrl: "https://www.google.com/search?q={query}"
            property string windowFocusCuePresetId: "reveal"
            property var windowFocusCueCustomPresets: []
            property string windowFocusCueColor: ""
            property string windowFocusCueScope: "window"
            property real windowFocusCueSpotlightStrength: 0.42
            property var workspaceContexts: []
            property var windowRules: []
            property bool privacyIndicatorEnabled: true
            property bool performanceOverlayEnabled: false
            property string performanceOverlayScreen: ""
            property string performanceOverlayMode: "trends"
            property string performanceOverlayTargetApp: ""
            property real performanceOverlayPositionX: 0.04
            property real performanceOverlayPositionY: 0.08
            property bool performanceOverlayPositionLocked: false
            property int performanceOverlayWidth: 316
            property int performanceOverlayGraphHeight: 52
            property bool performanceOverlayShowCpu: true
            property bool performanceOverlayShowMemory: true
            property bool performanceOverlayShowSystemReference: true
            property bool performanceOverlayShowShellFps: false
            property bool performanceOverlayShowFrameTime: false
            property bool performanceOverlayShowAppFps: true
            property bool performanceOverlayShowPresentInterval: true
            property int performanceOverlaySampleIntervalMs: 2000
            property bool performanceOverlayFadeWhenIdle: true
            property int performanceOverlayIdleDelayMs: 5000
            property string performanceOverlayTextColor: ""
            property real performanceOverlayTextScale: 1
            property real performanceOverlayBackdropOpacity: 0.14
            property bool performanceOverlayTextOutline: true
            property string performanceOverlayTextWeight: "bold"
            property bool navidromeEnabled: false
            property bool navidromeRememberPassword: false
            property string navidromeUrl: ""
            property string navidromeUsername: ""
            property var wallpaperDirectories: []
            property var editorHorizontalSplitWeights: [0.7 / 7.5, 6 / 7.5, 0.8 / 7.5]
            property var editorVerticalSplitWeights: [0.8, 0.2]
        }
    }

    FileView {
        id: legacyConfigFile
        path: Quickshell.statePath("settings.json")
        printErrors: false
        onLoaded: {
            const source = text();
            try {
                const parsed = JSON.parse(source);
                root.legacyConfigValid = parsed !== null && typeof parsed === "object" && !Array.isArray(parsed);
                root.legacyConfigText = root.legacyConfigValid ? source : "";
            } catch (exception) {
                root.legacyConfigValid = false;
                root.legacyConfigText = "";
            }
            root.legacyConfigResolved = true;
            root.finishMissingConfig();
        }
        onLoadFailed: {
            root.legacyConfigResolved = true;
            root.finishMissingConfig();
        }
    }
}
