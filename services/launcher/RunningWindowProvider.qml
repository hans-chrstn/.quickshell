pragma Singleton

import QtQuick
import Quickshell
import qs.core
import qs.services.windows
import qs.services.settings
import qs.services.controlcenter
import "../windows"
import "LauncherIndex.js" as LauncherIndex
import "../windows/WindowModel.js" as WindowModel

LauncherProvider {
    providerId: "running-windows"

    function search(query) {
        if (!enabled)
            return [];
        return WindowModel.search(WindowService.windows, query, LauncherIndex.fuzzyScore, 12).map(window => {
            const screen = Quickshell.screens.find(candidate => candidate.name === window.screenName);
            const rectangle = WindowModel.cueRectangle(window, screen);
            return {
                id: window.id,
                providerId: providerId,
                kind: "running-window",
                windowAddress: window.address,
                title: window.title,
                subtitle: [window.workspaceName, window.screenName].filter(Boolean).join(" · "),
                icon: window.appId || "application-x-executable",
                glyph: "window",
                preview: rectangle && screen ? {
                    x: rectangle.x / screen.width,
                    y: rectangle.y / screen.height,
                    width: rectangle.width / screen.width,
                    height: rectangle.height / screen.height
                } : null,
                actions: [
                    {
                        id: "rules",
                        name: "Rules"
                    }
                ],
                score: window.score
            };
        });
    }

    function execute(result) {
        return WindowService.focus(result?.windowAddress || "");
    }

    function executeAction(result, actionId) {
        const window = WindowService.resolve(result?.windowAddress || "");
        if (actionId !== "rules" || !window || !WindowRulesService.edit(window.appId))
            return false;
        Qt.callLater(() => {
            if (ControlCenterService.openPinnedItem("settings", window.screenName))
                SettingsService.openCategory("window_rules", window.screenName);
        });
        return true;
    }
}
