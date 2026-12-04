pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../../components/layout/BoundedSplitModel.js" as SplitModel
import "../../core/JsonCopy.js" as JsonCopy
import "../audio/AudioAliasModel.js" as AudioAliasModel
import "../audio/AudioRoutePolicyModel.js" as AudioRoutePolicyModel
import "../audio/AudioSceneModel.js" as AudioSceneModel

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
    property alias navidromeEnabled: data.navidromeEnabled
    property alias navidromeRememberPassword: data.navidromeRememberPassword
    property alias navidromeUrl: data.navidromeUrl
    property alias navidromeUsername: data.navidromeUsername
    property alias wallpaperDirectories: data.wallpaperDirectories
    property alias editorHorizontalSplitWeights: data.editorHorizontalSplitWeights
    property alias editorVerticalSplitWeights: data.editorVerticalSplitWeights

    property bool loaded: false
    property string error: ""
    readonly property int currentSchemaVersion: 8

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
        audioScenes = normalized;
        markDirty();
        return true;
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
            error: error
        };
    }

    function markDirty() {
        if (loaded)
            saveTimer.restart();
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
        for (const key in settingSchema) {
            const normalized = normalizedSetting(key, data[key]);
            if (data[key] !== normalized) {
                data[key] = normalized;
                changed = true;
            }
        }
        const directories = normalizedDirectories(wallpaperDirectories);
        if (JSON.stringify(directories) !== JSON.stringify(wallpaperDirectories)) {
            wallpaperDirectories = directories;
            changed = true;
        }
        const horizontalWeights = normalizedSplitWeights(editorHorizontalSplitWeights, 3, [0.7 / 7.5, 6 / 7.5, 0.8 / 7.5]);
        const verticalWeights = normalizedSplitWeights(editorVerticalSplitWeights, 2, [0.8, 0.2]);
        if (JSON.stringify(horizontalWeights) !== JSON.stringify(editorHorizontalSplitWeights)) {
            editorHorizontalSplitWeights = horizontalWeights;
            changed = true;
        }
        if (JSON.stringify(verticalWeights) !== JSON.stringify(editorVerticalSplitWeights)) {
            editorVerticalSplitWeights = verticalWeights;
            changed = true;
        }
        const aliases = AudioAliasModel.normalizedAliases(audioDeviceAliases);
        if (JSON.stringify(aliases) !== JSON.stringify(audioDeviceAliases)) {
            audioDeviceAliases = aliases;
            changed = true;
        }
        const routePolicies = AudioRoutePolicyModel.normalizedPolicies(audioRoutePolicies);
        if (JSON.stringify(routePolicies) !== JSON.stringify(audioRoutePolicies)) {
            audioRoutePolicies = routePolicies;
            changed = true;
        }
        const scenes = AudioSceneModel.normalizedScenes(audioScenes);
        if (JSON.stringify(scenes) !== JSON.stringify(audioScenes)) {
            audioScenes = scenes;
            changed = true;
        }
        if (changed)
            markDirty();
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
        path: Quickshell.statePath("settings.json")
        watchChanges: true
        printErrors: false
        onAdapterUpdated: if (root.loaded)
            saveTimer.restart()
        onFileChanged: reloadTimer.restart()
        onLoaded: {
            root.loaded = true;
            try {
                JSON.parse(text());
                root.error = "";
                root.validateLoadedData();
            } catch (exception) {
                root.error = "Configuration JSON is invalid; defaults are active";
            }
        }
        onLoadFailed: failure => {
            root.loaded = true;
            if (failure === FileViewError.FileNotFound)
                root.error = "";
            else
                root.error = "Configuration could not be loaded; defaults are active";
        }

        JsonAdapter {
            id: data
            property int schemaVersion: 8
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
            property bool navidromeEnabled: false
            property bool navidromeRememberPassword: false
            property string navidromeUrl: ""
            property string navidromeUsername: ""
            property var wallpaperDirectories: []
            property var editorHorizontalSplitWeights: [0.7 / 7.5, 6 / 7.5, 0.8 / 7.5]
            property var editorVerticalSplitWeights: [0.8, 0.2]
        }
    }
}
