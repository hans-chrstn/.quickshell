import QtQuick
import qs.components.lifecycle
import qs.services.settings

Item {
    id: root

    required property string screenName
    property bool pageActive: true
    readonly property string pageId: SettingsService.currentPage

    function pageSource(pageId) {
        switch (pageId) {
        case "displays":
            return Qt.resolvedUrl("DisplaySettingsPage.qml");
        case "wallpaper":
            return Qt.resolvedUrl("WallpaperSettingsPage.qml");
        case "wallpaper_options":
            return Qt.resolvedUrl("WallpaperOptionsPage.qml");
        case "wallpaper_optimization":
            return Qt.resolvedUrl("WallpaperOptimizationPage.qml");
        case "wallpaper_cache":
            return Qt.resolvedUrl("WallpaperCachePage.qml");
        case "wallpaper_directory":
            return Qt.resolvedUrl("WallpaperDirectoryPage.qml");
        case "wallpaper_file":
            return Qt.resolvedUrl("WallpaperFilePage.qml");
        case "wallpaper_adjust":
            return Qt.resolvedUrl("WallpaperPlacementPage.qml");
        case "island_style":
            return Qt.resolvedUrl("IslandStylePage.qml");
        case "motion":
            return Qt.resolvedUrl("MotionSettingsPage.qml");
        case "music_sources":
            return Qt.resolvedUrl("MusicSourcesPage.qml");
        case "behavior":
            return Qt.resolvedUrl("BehaviorSettingsPage.qml");
        case "launcher_search":
            return Qt.resolvedUrl("LauncherSearchPage.qml");
        case "focus_cue":
            return Qt.resolvedUrl("WindowFocusSettingsPage.qml");
        case "workspace_contexts":
            return Qt.resolvedUrl("WorkspaceContextsPage.qml");
        case "window_rules":
            return Qt.resolvedUrl("WindowRulesPage.qml");
        case "audio_automations":
            return Qt.resolvedUrl("AudioAutomationsPage.qml");
        case "shortcuts":
            return Qt.resolvedUrl("ShortcutExplorerPage.qml");
        case "privacy":
            return Qt.resolvedUrl("PrivacySettingsPage.qml");
        case "default_apps":
            return Qt.resolvedUrl("DefaultAppsPage.qml");
        case "analytics_lifecycle":
            return Qt.resolvedUrl("LifecycleAnalyticsPage.qml");
        case "analytics_wallpaper":
            return Qt.resolvedUrl("WallpaperAnalyticsPage.qml");
        case "analytics_performance":
            return Qt.resolvedUrl("PerformanceAnalyticsPage.qml");
        case "developer_advanced":
            return Qt.resolvedUrl("AdvancedDeveloperPage.qml");
        case "developer_lifecycle":
            return Qt.resolvedUrl("LifecycleDeveloperPage.qml");
        default:
            return Qt.resolvedUrl("SettingsSubpageMenu.qml");
        }
    }

    LifecycleLoader {
        anchors.fill: parent
        resourceId: "settings.page." + root.screenName + "." + (root.pageId || "category-menu")
        owner: "settings." + root.screenName
        restorationSource: "SettingsService route and ConfigService"
        classification: "active-only"
        registrationEnabled: root.screenName.length > 0
        requestedActive: root.pageActive
        retentionReason: root.pageActive ? "selected-route" : ""
        evictionReason: root.pageActive ? "" : "route-hidden"
        source: root.pageSource(root.pageId)
    }
}
