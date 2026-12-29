pragma Singleton

import QtQuick
import Quickshell
import qs.core
import qs.services.settings
import "../settings/SettingsSearch.js" as SettingsSearch

LauncherProvider {
    id: root

    providerId: "settings"

    function search(query) {
        const text = String(query || "").trim();
        if (!enabled || text.length < 2)
            return [];
        return SettingsSearch.search(SettingsService.categories, text, 8).map(entry => ({
                    id: "setting:" + entry.id,
                    providerId: providerId,
                    kind: "setting",
                    pageId: entry.id,
                    title: entry.title,
                    subtitle: entry.categoryTitle,
                    icon: "preferences-system",
                    glyph: "settings",
                    actions: [],
                    score: Math.min(720, entry.score * 6)
                }));
    }

    function execute(result) {
        SettingsService.openCategory(result?.pageId || "", result?.screenName || "");
    }
}
